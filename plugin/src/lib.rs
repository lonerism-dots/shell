mod bridge;
mod compositors {
    pub mod compositor;
    mod hyprland;
}
mod formats {
    pub mod json;
    pub mod symbols;
    pub mod toml;
    pub mod value_writer;
}
mod panics;
mod system {
    pub mod file_system;
    pub mod sys_info;
}
#[cfg(test)]
mod test_support {
    pub mod hyprland;
    pub mod value_writer;
}
