use std::collections::HashMap;
use std::io::{Read, Write};
use std::os::unix::net::{UnixListener, UnixStream};
use std::sync::{Arc, Mutex, MutexGuard, PoisonError};
use std::thread::{self, JoinHandle};
use std::time::{Duration, Instant};

use tempfile::TempDir;

const REQUESTS: &str = ".socket.sock";
const EVENTS: &str = ".socket2.sock";
const WAIT: Duration = Duration::from_secs(5);

pub struct TestHyprland {
    directory: TempDir,
    shared: Arc<Mutex<Shared>>,
    threads: Vec<JoinHandle<()>>,
}

#[derive(Default)]
struct Shared {
    answers: HashMap<String, String>,
    requests: Vec<String>,
    event_readers: Vec<UnixStream>,
    stopping: bool,
}

impl TestHyprland {
    pub fn start() -> TestHyprland {
        let directory = tempfile::tempdir().expect("a temporary directory");
        let requests = UnixListener::bind(directory.path().join(REQUESTS)).expect("bind requests");
        let events = UnixListener::bind(directory.path().join(EVENTS)).expect("bind events");
        let shared = Arc::new(Mutex::new(Shared::default()));
        let threads = vec![
            serve(requests, Arc::clone(&shared), answer),
            serve(events, Arc::clone(&shared), keep_event_reader),
        ];
        TestHyprland {
            directory,
            shared,
            threads,
        }
    }

    pub fn directory(&self) -> &str {
        self.directory.path().to_str().expect("a UTF-8 path")
    }

    pub fn answer(&self, request: &str, answer: &str) {
        lock(&self.shared)
            .answers
            .insert(request.to_string(), answer.to_string());
    }

    pub fn answer_option(&self, name: &str, field: &str) {
        self.answer(
            &format!("j/getoption {name}"),
            &format!(r#"{{"option": "{name}", {field}, "set": true }}"#),
        );
    }

    pub fn answer_layouts(&self, layout: &str, active_index: usize) {
        self.answer(
            "j/devices",
            &devices(&[keyboard(layout, active_index, true)]),
        );
    }

    pub fn requests(&self) -> Vec<String> {
        lock(&self.shared).requests.clone()
    }

    pub fn send_events(&self, text: &str) {
        let deadline = Instant::now() + WAIT;
        loop {
            let mut shared = lock(&self.shared);
            if !shared.event_readers.is_empty() {
                for reader in &mut shared.event_readers {
                    let _ = reader.write_all(text.as_bytes());
                }
                return;
            }
            drop(shared);
            assert!(Instant::now() < deadline, "nothing reads the events");
            thread::sleep(Duration::from_millis(10));
        }
    }
}

impl Drop for TestHyprland {
    fn drop(&mut self) {
        lock(&self.shared).stopping = true;
        // A connection ends each thread's wait in accept().
        for name in [REQUESTS, EVENTS] {
            let _ = UnixStream::connect(self.directory.path().join(name));
        }
        for thread in self.threads.drain(..) {
            let _ = thread.join();
        }
    }
}

pub fn devices(keyboards: &[String]) -> String {
    format!(
        r#"{{"mice": [], "keyboards": [{}], "tablets": [], "touch": [], "switches": []}}"#,
        keyboards.join(", ")
    )
}

pub fn keyboard(layout: &str, active_index: usize, main: bool) -> String {
    format!(
        r#"{{"address": "0x1", "name": "keyboard", "sysname": "", "rules": "", "model": "", "layout": "{layout}", "variant": "", "options": "", "active_layout_index": {active_index}, "active_keymap": "", "capsLock": false, "numLock": false, "main": {main}}}"#
    )
}

fn serve(
    listener: UnixListener,
    shared: Arc<Mutex<Shared>>,
    connected: fn(UnixStream, &Mutex<Shared>),
) -> JoinHandle<()> {
    thread::spawn(move || {
        for stream in listener.incoming() {
            if lock(&shared).stopping {
                return;
            }
            if let Ok(stream) = stream {
                connected(stream, &shared);
            }
        }
    })
}

// Recorded before the answer, so a request is there once its client returns.
fn answer(mut stream: UnixStream, shared: &Mutex<Shared>) {
    let mut request = [0; 4096];
    let _ = stream.set_read_timeout(Some(WAIT));
    let Ok(read) = stream.read(&mut request) else {
        return;
    };
    let request = String::from_utf8_lossy(&request[..read]).into_owned();
    let answer = {
        let mut shared = lock(shared);
        shared.requests.push(request.clone());
        shared
            .answers
            .get(&request)
            .cloned()
            .unwrap_or_else(|| "unknown request".to_string())
    };
    let _ = stream.write_all(answer.as_bytes());
}

fn keep_event_reader(stream: UnixStream, shared: &Mutex<Shared>) {
    lock(shared).event_readers.push(stream);
}

fn lock(shared: &Mutex<Shared>) -> MutexGuard<'_, Shared> {
    shared.lock().unwrap_or_else(PoisonError::into_inner)
}
