use std::fs;
use std::io::ErrorKind;

use crate::panics;

pub struct SysInfo;

impl SysInfo {
    pub fn product_type() -> String {
        panics::catch(os_release_id).unwrap_or_default()
    }

    pub fn machine_host_name() -> String {
        panics::catch(kernel_host_name).unwrap_or_default()
    }
}

// os-release(5): /usr/lib/os-release only when /etc/os-release is missing.
fn os_release_id() -> String {
    let text = match fs::read_to_string("/etc/os-release") {
        Err(error) if error.kind() == ErrorKind::NotFound => {
            fs::read_to_string("/usr/lib/os-release")
        }
        read => read,
    };
    let Ok(text) = text else {
        return String::new();
    };
    text.lines()
        .filter_map(|line| line.strip_prefix("ID="))
        .next_back()
        .map(unquote)
        .unwrap_or_default()
}

fn unquote(value: &str) -> String {
    ['"', '\'']
        .iter()
        .find_map(|&quote| value.strip_prefix(quote)?.strip_suffix(quote))
        .unwrap_or(value)
        .to_string()
}

fn kernel_host_name() -> String {
    fs::read_to_string("/proc/sys/kernel/hostname")
        .map(|name| name.trim_end_matches('\n').to_string())
        .unwrap_or_default()
}

#[cfg(test)]
mod tests;
