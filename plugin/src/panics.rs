use std::any::Any;
use std::panic::{self, AssertUnwindSafe};
use std::sync::Once;

// Err carries the panic's message. The caller drops what the work left
// half-written, which AssertUnwindSafe relies on.
pub fn catch<T>(work: impl FnOnce() -> T) -> Result<T, String> {
    // Rust prints every panic, caught or not, and the shell's log is for
    // Quickshell, QML and Qt. A test keeps the default hook for its assertions.
    static SILENT: Once = Once::new();
    if cfg!(not(test)) {
        SILENT.call_once(|| panic::set_hook(Box::new(|_| {})));
    }
    panic::catch_unwind(AssertUnwindSafe(work)).map_err(|payload| message(payload.as_ref()))
}

fn message(payload: &(dyn Any + Send)) -> String {
    if let Some(text) = payload.downcast_ref::<&str>() {
        text.to_string()
    } else if let Some(text) = payload.downcast_ref::<String>() {
        text.clone()
    } else {
        "a panic without a message".to_string()
    }
}

#[cfg(test)]
mod tests;
