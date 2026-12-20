use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::mpsc::{self, Receiver, Sender};
use std::sync::{Arc, Mutex, MutexGuard, PoisonError};
use std::thread::{self, JoinHandle};

use cxx::UniquePtr;

use super::hyprland::{self, Event, Hyprland, Refresh};
use crate::bridge::ffi::{CompositorKeyboardLayouts, CompositorOptions, CompositorSink};
use crate::panics;

pub struct Compositor {
    state: Arc<Mutex<State>>,
    stopping: Arc<AtomicBool>,
    messages: Sender<Message>,
    worker: Option<JoinHandle<()>>,
}

// Qt's thread sets the directory; the worker thread fills in the rest.
struct State {
    hyprland_directory: String,
    options: CompositorOptions,
    keyboard_layouts: CompositorKeyboardLayouts,
}

enum Message {
    Work(Work),
    Stop,
}

enum Work {
    Connect(String),
    NextKeyboardLayout,
    SetLayerBlur {
        layer_namespace: String,
        blur: bool,
        ignore_alpha: f64,
    },
    Event {
        connection: u64,
        event: Event,
    },
}

// The sink only calls QMetaObject::invokeMethod, which is thread-safe.
unsafe impl Send for CompositorSink {}

impl CompositorOptions {
    pub fn unknown() -> CompositorOptions {
        CompositorOptions {
            radius: -1,
            rounding_power: -1.0,
            gap_top: -1,
            gap_right: -1,
            gap_bottom: -1,
            gap_left: -1,
            border_size: -1,
        }
    }
}

impl CompositorKeyboardLayouts {
    pub fn unknown() -> CompositorKeyboardLayouts {
        CompositorKeyboardLayouts {
            codes: Vec::new(),
            active_index: -1,
        }
    }
}

impl Compositor {
    pub fn create(sink: UniquePtr<CompositorSink>) -> Box<Compositor> {
        let state = Arc::new(Mutex::new(State::unknown(String::new())));
        let stopping = Arc::new(AtomicBool::new(false));
        let (messages, inbox) = mpsc::channel();
        let worker = Worker {
            state: Arc::clone(&state),
            stopping: Arc::clone(&stopping),
            messages: messages.clone(),
            sink,
            hyprland: None,
            connection: 0,
        };
        let thread = panics::catch(|| {
            thread::Builder::new()
                .name("lonerism-comp".to_string())
                .spawn(move || worker.run(&inbox))
                .ok()
        })
        .ok()
        .flatten();
        Box::new(Compositor {
            state,
            stopping,
            messages,
            worker: thread,
        })
    }

    pub fn hyprland_directory(&self) -> String {
        panics::catch(|| self.lock().hyprland_directory.clone()).unwrap_or_default()
    }

    pub fn set_hyprland_directory(&self, directory: &str) {
        let _ = panics::catch(|| {
            let mut state = self.lock();
            if state.hyprland_directory == directory {
                return;
            }
            *state = State::unknown(directory.to_string());
            drop(state);
            let _ = self
                .messages
                .send(Message::Work(Work::Connect(directory.to_string())));
        });
    }

    pub fn name(&self) -> String {
        panics::catch(|| {
            if self.lock().hyprland_directory.is_empty() {
                String::new()
            } else {
                hyprland::NAME.to_string()
            }
        })
        .unwrap_or_default()
    }

    pub fn options(&self) -> CompositorOptions {
        panics::catch(|| self.lock().options.clone())
            .unwrap_or_else(|_| CompositorOptions::unknown())
    }

    pub fn keyboard_layouts(&self) -> CompositorKeyboardLayouts {
        panics::catch(|| self.lock().keyboard_layouts.clone())
            .unwrap_or_else(|_| CompositorKeyboardLayouts::unknown())
    }

    pub fn next_keyboard_layout(&self) {
        self.send(Work::NextKeyboardLayout);
    }

    pub fn set_layer_blur(&self, layer_namespace: &str, blur: bool, ignore_alpha: f64) {
        self.send(Work::SetLayerBlur {
            layer_namespace: layer_namespace.to_string(),
            blur,
            ignore_alpha,
        });
    }

    fn send(&self, work: Work) {
        let _ = panics::catch(|| self.messages.send(Message::Work(work)));
    }

    fn lock(&self) -> MutexGuard<'_, State> {
        lock(&self.state)
    }
}

impl Drop for Compositor {
    fn drop(&mut self) {
        self.stopping.store(true, Ordering::Relaxed);
        let _ = self.messages.send(Message::Stop);
        if let Some(worker) = self.worker.take() {
            let _ = worker.join();
        }
    }
}

impl State {
    fn unknown(hyprland_directory: String) -> State {
        State {
            hyprland_directory,
            options: CompositorOptions::unknown(),
            keyboard_layouts: CompositorKeyboardLayouts::unknown(),
        }
    }
}

// Values are assigned whole, so a panic never leaves one half-written.
fn lock(state: &Mutex<State>) -> MutexGuard<'_, State> {
    state.lock().unwrap_or_else(PoisonError::into_inner)
}

struct Worker {
    state: Arc<Mutex<State>>,
    stopping: Arc<AtomicBool>,
    messages: Sender<Message>,
    sink: UniquePtr<CompositorSink>,
    hyprland: Option<Hyprland>,
    // Numbers the connections, so that events of a closed one are dropped.
    connection: u64,
}

impl Worker {
    fn run(mut self, inbox: &Receiver<Message>) {
        let mut panicked = false;
        while let Ok(Message::Work(work)) = inbox.recv() {
            panicked = panics::catch(|| {
                // A panic while connecting can leave no connection.
                if panicked && self.hyprland.is_none() {
                    let directory = lock(&self.state).hyprland_directory.clone();
                    self.connect(&directory);
                }
                self.handle(work);
            })
            .is_err();
        }
    }

    fn handle(&mut self, work: Work) {
        match work {
            Work::Connect(directory) => self.connect(&directory),
            Work::NextKeyboardLayout => self.next_keyboard_layout(),
            Work::SetLayerBlur {
                layer_namespace,
                blur,
                ignore_alpha,
            } => {
                if let Some(hyprland) = &mut self.hyprland {
                    hyprland.set_layer_blur(&layer_namespace, blur, ignore_alpha);
                }
            }
            Work::Event { connection, event } => {
                let refresh = match &self.hyprland {
                    Some(hyprland) if connection == self.connection => hyprland.handle(&event),
                    _ => return,
                };
                self.refresh(&refresh);
            }
        }
    }

    fn connect(&mut self, directory: &str) {
        self.hyprland = None;
        self.connection += 1;
        if let Some(sink) = self.sink.as_ref() {
            sink.hyprland_directory_changed();
            sink.name_changed();
            sink.options_changed();
            sink.keyboard_layouts_changed();
        }
        if directory.is_empty() {
            return;
        }
        let messages = self.messages.clone();
        let connection = self.connection;
        let on_event = move |event| {
            let _ = messages.send(Message::Work(Work::Event { connection, event }));
        };
        self.hyprland = Some(Hyprland::connect(
            directory,
            Arc::clone(&self.stopping),
            on_event,
        ));
        self.refresh(&Refresh {
            options: true,
            keyboard_layouts: true,
        });
    }

    fn next_keyboard_layout(&self) {
        let Some(hyprland) = &self.hyprland else {
            return;
        };
        let layouts = lock(&self.state).keyboard_layouts.clone();
        let count = layouts.codes.len();
        let Ok(active) = usize::try_from(layouts.active_index) else {
            return;
        };
        if count < 2 {
            return;
        }
        hyprland.set_keyboard_layout((active + 1) % count);
        self.refresh(&Refresh {
            options: false,
            keyboard_layouts: true,
        });
    }

    fn refresh(&self, refresh: &Refresh) {
        let Some(hyprland) = &self.hyprland else {
            return;
        };
        if refresh.options {
            self.store(
                hyprland.directory(),
                |state| &mut state.options,
                hyprland.options(),
                CompositorSink::options_changed,
            );
        }
        if refresh.keyboard_layouts {
            self.store(
                hyprland.directory(),
                |state| &mut state.keyboard_layouts,
                hyprland.keyboard_layouts(),
                CompositorSink::keyboard_layouts_changed,
            );
        }
    }

    // A late answer for another directory leaves the state alone.
    fn store<T: PartialEq>(
        &self,
        directory: &str,
        field: fn(&mut State) -> &mut T,
        value: T,
        changed: fn(&CompositorSink),
    ) {
        let mut state = lock(&self.state);
        if state.hyprland_directory != directory || *field(&mut state) == value {
            return;
        }
        *field(&mut state) = value;
        drop(state);
        if let Some(sink) = self.sink.as_ref() {
            changed(sink);
        }
    }
}

#[cfg(test)]
mod tests;
