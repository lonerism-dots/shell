use std::collections::HashMap;
use std::io::{ErrorKind, Read, Write};
use std::net::Shutdown;
use std::os::unix::net::UnixStream;
use std::path::Path;
use std::sync::Arc;
use std::sync::atomic::{AtomicBool, Ordering};
use std::thread::{self, JoinHandle};
use std::time::{Duration, Instant};

use serde_json::Value;

use crate::bridge::ffi::{CompositorKeyboardLayouts, CompositorOptions};
use crate::panics;

pub const NAME: &str = "Hyprland";

const REQUEST_TIMEOUT: Duration = Duration::from_millis(500);

pub struct Event {
    reloaded: bool,
    layout_switched: bool,
}

pub struct Refresh {
    pub options: bool,
    pub keyboard_layouts: bool,
}

pub struct Hyprland {
    directory: String,
    // Set on destruction, so that the requests left return at once.
    stopping: Arc<AtomicBool>,
    _events: Option<Events>,
    layer_rules: HashMap<String, String>,
}

impl Hyprland {
    // Calls `on_event` on the thread that reads the event socket.
    pub fn connect(
        directory: &str,
        stopping: Arc<AtomicBool>,
        on_event: impl Fn(Event) + Send + 'static,
    ) -> Hyprland {
        Hyprland {
            directory: directory.to_string(),
            stopping,
            _events: Events::listen(directory, on_event),
            layer_rules: HashMap::new(),
        }
    }

    pub fn directory(&self) -> &str {
        &self.directory
    }

    pub fn options(&self) -> CompositorOptions {
        let mut options = CompositorOptions::unknown();
        options.radius = parse_int(&self.request("j/getoption decoration:rounding"));
        options.rounding_power =
            parse_float(&self.request("j/getoption decoration:rounding_power"));
        if let Some([top, right, bottom, left]) =
            parse_gaps(&self.request("j/getoption general:gaps_out"))
        {
            options.gap_top = top;
            options.gap_right = right;
            options.gap_bottom = bottom;
            options.gap_left = left;
        }
        options.border_size = parse_int(&self.request("j/getoption general:border_size"));
        options
    }

    pub fn keyboard_layouts(&self) -> CompositorKeyboardLayouts {
        parse_devices(&self.request("j/devices"))
    }

    pub fn set_keyboard_layout(&self, index: usize) {
        self.request(&format!("switchxkblayout all {index}"));
    }

    pub fn set_layer_blur(&mut self, layer_namespace: &str, blur: bool, ignore_alpha: f64) {
        let Some(rule) = layer_blur_request(layer_namespace, blur, ignore_alpha) else {
            return;
        };
        // #FIXME Every instance of the shell sends a rule of this name, so a
        // second one replaces the rule of the first, which sends it again only
        // when Hyprland reloads its config.
        if self.layer_rules.get(layer_namespace) == Some(&rule) {
            return;
        }
        self.request(&rule);
        self.layer_rules.insert(layer_namespace.to_string(), rule);
    }

    pub fn handle(&self, event: &Event) -> Refresh {
        // Hyprland drops layer rules on reload.
        if event.reloaded {
            for rule in self.layer_rules.values() {
                self.request(rule);
            }
        }
        Refresh {
            options: event.reloaded,
            keyboard_layouts: event.reloaded || event.layout_switched,
        }
    }

    fn request(&self, text: &str) -> Vec<u8> {
        let mut answer = Vec::new();
        if self.stopping.load(Ordering::Relaxed) {
            return answer;
        }
        let deadline = Instant::now() + REQUEST_TIMEOUT;
        let path = Path::new(&self.directory).join(".socket.sock");
        let Ok(mut socket) = UnixStream::connect(path) else {
            return answer;
        };
        let Some(left) = time_left(deadline) else {
            return answer;
        };
        if socket.set_write_timeout(Some(left)).is_err()
            || socket.write_all(text.as_bytes()).is_err()
        {
            return answer;
        }
        let mut chunk = [0; 4096];
        while let Some(left) = time_left(deadline) {
            if socket.set_read_timeout(Some(left)).is_err() {
                break;
            }
            match socket.read(&mut chunk) {
                Ok(0) => break,
                Ok(read) => answer.extend_from_slice(&chunk[..read]),
                Err(error) if error.kind() == ErrorKind::Interrupted => {}
                Err(_) => break,
            }
        }
        answer
    }
}

struct Events {
    socket: UnixStream,
    reader: Option<JoinHandle<()>>,
}

impl Events {
    fn listen(directory: &str, on_event: impl Fn(Event) + Send + 'static) -> Option<Events> {
        let socket = UnixStream::connect(Path::new(directory).join(".socket2.sock")).ok()?;
        let handle = socket.try_clone().ok()?;
        let reader = thread::Builder::new()
            .name("lonerism-hypr".to_string())
            .spawn(move || read_events(socket, &on_event))
            .ok()?;
        Some(Events {
            socket: handle,
            reader: Some(reader),
        })
    }
}

impl Drop for Events {
    fn drop(&mut self) {
        // Ends the reader's blocking read.
        let _ = self.socket.shutdown(Shutdown::Both);
        if let Some(reader) = self.reader.take() {
            let _ = reader.join();
        }
    }
}

fn read_events(mut socket: UnixStream, on_event: &impl Fn(Event)) {
    let mut pending = Vec::new();
    let mut chunk = [0; 4096];
    loop {
        let read = match socket.read(&mut chunk) {
            Ok(0) => return,
            Ok(read) => read,
            Err(error) if error.kind() == ErrorKind::Interrupted => continue,
            Err(_) => return,
        };
        pending.extend_from_slice(&chunk[..read]);
        let handled = panics::catch(|| {
            let event = take_lines(&mut pending);
            if event.reloaded || event.layout_switched {
                on_event(event);
            }
        });
        if handled.is_err() {
            pending.clear();
        }
    }
}

fn take_lines(pending: &mut Vec<u8>) -> Event {
    let mut event = Event {
        reloaded: false,
        layout_switched: false,
    };
    while let Some(end) = pending.iter().position(|&byte| byte == b'\n') {
        let line = &pending[..end];
        event.reloaded |= line.starts_with(b"configreloaded");
        event.layout_switched |= line.starts_with(b"activelayout>>");
        pending.drain(..=end);
    }
    event
}

// None once the deadline is reached: a socket rejects a zero timeout.
fn time_left(deadline: Instant) -> Option<Duration> {
    Some(deadline.saturating_duration_since(Instant::now())).filter(|left| !left.is_zero())
}

fn parse_int(answer: &[u8]) -> i32 {
    field(answer, "int")
        .and_then(|value| value.as_i64())
        .and_then(|value| i32::try_from(value).ok())
        .unwrap_or(-1)
}

fn parse_float(answer: &[u8]) -> f64 {
    field(answer, "float")
        .and_then(|value| value.as_f64())
        .unwrap_or(-1.0)
}

fn parse_gaps(answer: &[u8]) -> Option<[i32; 4]> {
    let css = field(answer, "css")?;
    let sides = css
        .as_str()?
        .split(' ')
        .filter(|part| !part.is_empty())
        .map(str::parse)
        .collect::<Result<Vec<i32>, _>>()
        .ok()?;
    match sides[..] {
        [all] => Some([all; 4]),
        [vertical, horizontal] => Some([vertical, horizontal, vertical, horizontal]),
        [top, horizontal, bottom] => Some([top, horizontal, bottom, horizontal]),
        [top, right, bottom, left] => Some([top, right, bottom, left]),
        _ => None,
    }
}

fn field(answer: &[u8], key: &str) -> Option<Value> {
    let mut object: Value = serde_json::from_slice(answer).ok()?;
    object.get_mut(key).map(Value::take)
}

fn parse_devices(answer: &[u8]) -> CompositorKeyboardLayouts {
    let devices: Value = serde_json::from_slice(answer).unwrap_or_default();
    let keyboards = devices
        .get("keyboards")
        .and_then(Value::as_array)
        .map(Vec::as_slice)
        .unwrap_or_default();
    let is_main = |keyboard: &&Value| keyboard.get("main").and_then(Value::as_bool) == Some(true);
    let Some(chosen) = keyboards.iter().find(is_main).or(keyboards.first()) else {
        return CompositorKeyboardLayouts::unknown();
    };
    let codes: Vec<String> = chosen
        .get("layout")
        .and_then(Value::as_str)
        .unwrap_or_default()
        .split(',')
        .map(|code| code.trim().to_string())
        .collect();
    let active_index = chosen
        .get("active_layout_index")
        .and_then(Value::as_u64)
        .and_then(|index| usize::try_from(index).ok())
        .filter(|&index| index < codes.len())
        .and_then(|index| i32::try_from(index).ok())
        .unwrap_or(-1);
    CompositorKeyboardLayouts {
        codes,
        active_index,
    }
}

// Named for the namespace, so that setting it again replaces the rule.
fn layer_blur_request(layer_namespace: &str, blur: bool, ignore_alpha: f64) -> Option<String> {
    let plain = !layer_namespace.is_empty()
        && layer_namespace
            .bytes()
            .all(|byte| byte.is_ascii_alphanumeric() || byte == b'-' || byte == b'_');
    if !plain || !(0.0..=1.0).contains(&ignore_alpha) {
        return None;
    }
    Some(format!(
        "eval hl.layer_rule({{ name = \"{layer_namespace}-blur\", match = {{ namespace = \"^{layer_namespace}$\" }}, blur = {blur}, ignore_alpha = {ignore_alpha:.3} }})"
    ))
}

#[cfg(test)]
mod tests;
