use std::collections::HashMap;
use std::fs::{self, Metadata, OpenOptions};
use std::io::{self, ErrorKind, Write};
use std::ops::ControlFlow;
use std::path::{Path, PathBuf};
use std::process;
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::mpsc::{self, Receiver, RecvTimeoutError, Sender};
use std::thread::{self, JoinHandle};
use std::time::{Duration, SystemTime};

use cxx::UniquePtr;
use notify::{RecommendedWatcher, RecursiveMode, Watcher};

use crate::bridge::ffi::{FileSystemRead, FileSystemSink, FileSystemWrite};
use crate::panics;

const QUIET: Duration = Duration::from_millis(50);

pub struct FileSystem {
    messages: Sender<Message>,
    thread: Option<JoinHandle<()>>,
}

enum Message {
    Command(Command),
    Changed,
    Stop,
}

enum Command {
    Watch {
        key: String,
        paths: Vec<String>,
        compare_content: bool,
    },
    Unwatch(String),
}

// The watch thread owns the sink. changed() only calls
// QMetaObject::invokeMethod, which is thread-safe.
unsafe impl Send for FileSystemSink {}

impl FileSystem {
    pub fn create(sink: UniquePtr<FileSystemSink>) -> Box<FileSystem> {
        let (messages, inbox) = mpsc::channel();
        let events = messages.clone();
        let thread = panics::catch(|| {
            thread::Builder::new()
                .name("lonerism-watch".to_string())
                .spawn(move || watch_files(&inbox, &events, &sink))
                .ok()
        })
        .ok()
        .flatten();
        Box::new(FileSystem { messages, thread })
    }

    pub fn watch(&self, key: &str, paths: Vec<String>, compare_content: bool) {
        let command = Command::Watch {
            key: key.to_string(),
            paths,
            compare_content,
        };
        let _ = panics::catch(|| self.messages.send(Message::Command(command)));
    }

    pub fn unwatch(&self, key: &str) {
        let command = Command::Unwatch(key.to_string());
        let _ = panics::catch(|| self.messages.send(Message::Command(command)));
    }

    pub fn directories(path: &str) -> Vec<String> {
        panics::catch(|| entries(path, Metadata::is_dir)).unwrap_or_default()
    }

    pub fn files(path: &str) -> Vec<String> {
        panics::catch(|| entries(path, Metadata::is_file)).unwrap_or_default()
    }

    pub fn read(path: &str) -> FileSystemRead {
        let failed = |missing, reason| FileSystemRead {
            ok: false,
            missing,
            text: String::new(),
            reason,
        };
        match panics::catch(|| fs::read(path)) {
            Ok(Ok(bytes)) => FileSystemRead {
                ok: true,
                missing: false,
                text: String::from_utf8_lossy(&bytes).into_owned(),
                reason: String::new(),
            },
            Ok(Err(error)) => failed(is_missing(path), error.to_string()),
            Err(reason) => failed(false, reason),
        }
    }

    pub fn write(path: &str, text: &str) -> FileSystemWrite {
        let reason = match panics::catch(|| replace(Path::new(path), text.as_bytes())) {
            Ok(Ok(())) => String::new(),
            Ok(Err(reason)) | Err(reason) => reason,
        };
        FileSystemWrite {
            ok: reason.is_empty(),
            reason,
        }
    }

    pub fn remove(path: &str) -> bool {
        panics::catch(|| {
            // Follows a symlink, so a symlink to a directory stays too.
            if fs::metadata(path).is_ok_and(|metadata| metadata.is_dir()) {
                return false;
            }
            match fs::symlink_metadata(path) {
                Ok(_) => fs::remove_file(path).is_ok(),
                Err(error) => error.kind() == ErrorKind::NotFound,
            }
        })
        .unwrap_or(false)
    }

    pub fn rename(path: &str, new_path: &str) -> bool {
        panics::catch(|| {
            let new_path = Path::new(new_path);
            // Without following a symlink, so a broken one counts as taken.
            if fs::symlink_metadata(new_path).is_ok() {
                return false;
            }
            let parent = new_path.parent().unwrap_or(Path::new(""));
            if !parent.as_os_str().is_empty() && fs::create_dir_all(parent).is_err() {
                return false;
            }
            fs::rename(path, new_path).is_ok()
        })
        .unwrap_or(false)
    }

    pub fn remove_directory(path: &str) -> bool {
        panics::catch(|| match fs::symlink_metadata(path) {
            Ok(metadata) if metadata.is_dir() => fs::remove_dir_all(path).is_ok(),
            Ok(_) => false,
            Err(error) => error.kind() == ErrorKind::NotFound,
        })
        .unwrap_or(false)
    }

    pub fn is_file(path: &str) -> bool {
        panics::catch(|| fs::metadata(path).is_ok_and(|metadata| metadata.is_file()))
            .unwrap_or(false)
    }
}

impl Drop for FileSystem {
    fn drop(&mut self) {
        let _ = self.messages.send(Message::Stop);
        if let Some(thread) = self.thread.take() {
            let _ = thread.join();
        }
    }
}

struct Watch {
    paths: Vec<String>,
    compare_content: bool,
    states: Vec<State>,
}

#[derive(Default, PartialEq)]
struct State {
    exists: bool,
    size: u64,
    modified: Option<SystemTime>,
    content: Option<Vec<u8>>,
}

struct Places {
    watcher: RecommendedWatcher,
    watched: Vec<PathBuf>,
}

fn watch_files(
    inbox: &Receiver<Message>,
    events: &Sender<Message>,
    sink: &UniquePtr<FileSystemSink>,
) {
    let mut watches: HashMap<String, Watch> = HashMap::new();
    let mut places: Option<Places> = None;
    loop {
        let handled = panics::catch(|| {
            if places.is_none() {
                places = new_places(events);
                watch_places(&mut places, &watches);
            }
            handle_next(inbox, &mut places, &mut watches, sink)
        });
        match handled {
            Ok(ControlFlow::Continue(())) => {}
            Ok(ControlFlow::Break(())) => return,
            Err(_) => places = None,
        }
    }
}

fn handle_next(
    inbox: &Receiver<Message>,
    places: &mut Option<Places>,
    watches: &mut HashMap<String, Watch>,
    sink: &UniquePtr<FileSystemSink>,
) -> ControlFlow<()> {
    match inbox.recv() {
        Ok(Message::Command(command)) => apply(command, places, watches, sink.as_ref()),
        Ok(Message::Changed) => {
            loop {
                match inbox.recv_timeout(QUIET) {
                    Ok(Message::Command(command)) => apply(command, places, watches, sink.as_ref()),
                    Ok(Message::Changed) => {}
                    Ok(Message::Stop) | Err(RecvTimeoutError::Disconnected) => {
                        return ControlFlow::Break(());
                    }
                    Err(RecvTimeoutError::Timeout) => break,
                }
            }
            // Watching first, so what appears meanwhile shows in the comparison.
            watch_places(places, watches);
            for (key, watch) in watches.iter_mut() {
                let changed = watch.changed_paths();
                if let (false, Some(sink)) = (changed.is_empty(), sink.as_ref()) {
                    sink.changed(key, &changed);
                }
            }
        }
        Ok(Message::Stop) | Err(_) => return ControlFlow::Break(()),
    }
    ControlFlow::Continue(())
}

fn apply(
    command: Command,
    places: &mut Option<Places>,
    watches: &mut HashMap<String, Watch>,
    sink: Option<&FileSystemSink>,
) {
    match command {
        Command::Watch {
            key,
            paths,
            compare_content,
        } => {
            let unchanged = watches.get(&key).is_some_and(|watch| {
                watch.paths == paths && watch.compare_content == compare_content
            });
            if unchanged {
                return;
            }
            watches.insert(
                key.clone(),
                Watch {
                    paths,
                    compare_content,
                    states: Vec::new(),
                },
            );
            watch_places(places, watches);
            if let Some(watch) = watches.get_mut(&key) {
                watch.states = watch
                    .paths
                    .iter()
                    .map(|path| state_of(path, watch.compare_content))
                    .collect();
                // Reconcile reads performed before the watch thread registered
                // the paths and recorded their initial state.
                if let Some(sink) = sink {
                    sink.changed(&key, &watch.paths);
                }
            }
        }
        Command::Unwatch(key) => {
            watches.remove(&key);
            watch_places(places, watches);
        }
    }
}

impl Watch {
    fn changed_paths(&mut self) -> Vec<String> {
        let compare_content = self.compare_content;
        let mut changed = Vec::new();
        for (path, remembered) in self.paths.iter().zip(self.states.iter_mut()) {
            let state = state_of(path, compare_content);
            if state != *remembered {
                *remembered = state;
                changed.push(path.clone());
            }
        }
        changed
    }
}

fn state_of(path: &str, compare_content: bool) -> State {
    let Ok(metadata) = fs::metadata(path) else {
        return State::default();
    };
    if compare_content && metadata.is_file() {
        return State {
            exists: true,
            content: fs::read(path).ok(),
            ..State::default()
        };
    }
    State {
        exists: true,
        size: if metadata.is_file() {
            metadata.len()
        } else {
            0
        },
        modified: metadata.modified().ok(),
        content: None,
    }
}

fn new_places(events: &Sender<Message>) -> Option<Places> {
    let events = events.clone();
    let watcher = notify::recommended_watcher(move |event: notify::Result<notify::Event>| {
        // Opening a file is no change, and the comparison opens files.
        if event.is_ok_and(|event| !event.kind.is_access()) {
            let _ = events.send(Message::Changed);
        }
    })
    .ok()?;
    Some(Places {
        watcher,
        watched: Vec::new(),
    })
}

fn watch_places(places: &mut Option<Places>, watches: &HashMap<String, Watch>) {
    let Some(places) = places else {
        return;
    };
    for place in places.watched.drain(..) {
        let _ = places.watcher.unwatch(&place);
    }
    let mut wanted = Vec::new();
    for path in watches.values().flat_map(|watch| &watch.paths) {
        let path = Path::new(path);
        if path.exists() {
            wanted.push(path.to_path_buf());
        }
        let mut directory = path.parent();
        while let Some(candidate) = directory.filter(|candidate| !candidate.as_os_str().is_empty())
        {
            if candidate.exists() {
                wanted.push(candidate.to_path_buf());
                break;
            }
            directory = candidate.parent();
        }
    }
    wanted.sort();
    wanted.dedup();
    for place in wanted {
        if places
            .watcher
            .watch(&place, RecursiveMode::NonRecursive)
            .is_ok()
        {
            places.watched.push(place);
        }
    }
}

// Symlinks are followed, so a broken one is left out.
fn entries(path: &str, wanted: fn(&Metadata) -> bool) -> Vec<String> {
    let Ok(directory) = fs::read_dir(path) else {
        return Vec::new();
    };
    let mut names: Vec<String> = directory
        .filter_map(|entry| {
            let entry = entry.ok()?;
            let name = entry.file_name().into_string().ok()?;
            let metadata = fs::metadata(entry.path()).ok()?;
            (!name.starts_with('.') && wanted(&metadata)).then_some(name)
        })
        .collect();
    names.sort();
    names
}

// Without following a symlink, so a broken one is not missing.
fn is_missing(path: &str) -> bool {
    fs::symlink_metadata(path).is_err_and(|error| error.kind() == ErrorKind::NotFound)
}

fn replace(path: &Path, bytes: &[u8]) -> Result<(), String> {
    let directory = path.parent().unwrap_or(Path::new(""));
    if !directory.as_os_str().is_empty() && fs::create_dir_all(directory).is_err() {
        return Err(format!(
            "the directory {} cannot be created",
            directory.display()
        ));
    }
    let name = path.file_name().unwrap_or_default().to_string_lossy();
    // Hidden, so listings leave it out while it is written.
    let temporary = directory.join(format!(".{name}.{}", unique_suffix()));
    let written = write_new(&temporary, path, bytes).and_then(|()| fs::rename(&temporary, path));
    if written.is_err() {
        let _ = fs::remove_file(&temporary);
    }
    written.map_err(|error| error.to_string())
}

fn write_new(temporary: &Path, replaced: &Path, bytes: &[u8]) -> io::Result<()> {
    let mut file = OpenOptions::new()
        .write(true)
        .create_new(true)
        .open(temporary)?;
    if let Ok(metadata) = fs::metadata(replaced) {
        file.set_permissions(metadata.permissions())?;
    }
    file.write_all(bytes)
}

fn unique_suffix() -> String {
    static COUNT: AtomicU64 = AtomicU64::new(0);
    format!(
        "{}-{}",
        process::id(),
        COUNT.fetch_add(1, Ordering::Relaxed)
    )
}

#[cfg(test)]
mod tests;
