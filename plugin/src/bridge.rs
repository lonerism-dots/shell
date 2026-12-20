use std::ffi::c_void;

use crate::compositors::compositor::Compositor;
use crate::formats::json::Json;
use crate::formats::symbols::Symbols;
use crate::formats::toml::Toml;
use crate::system::file_system::FileSystem;
use crate::system::sys_info::SysInfo;

// Rust functions catch their own panics: cxx aborts on one. C++ functions
// without a Result must not throw: cxx calls std::terminate.
#[cxx::bridge(namespace = "rustside")]
pub mod ffi {
    // --- VALUES ---

    #[namespace = ""]
    unsafe extern "C++" {
        include!("Bridge.h");

        type VariantWriter;

        #[cxx_name = "append"]
        fn append_bool(self: Pin<&mut VariantWriter>, value: bool);
        #[cxx_name = "append"]
        fn append_i64(self: Pin<&mut VariantWriter>, value: i64);
        #[cxx_name = "append"]
        fn append_f64(self: Pin<&mut VariantWriter>, value: f64);
        #[cxx_name = "append"]
        fn append_str(self: Pin<&mut VariantWriter>, value: &str);
        #[cxx_name = "appendNull"]
        fn append_null(self: Pin<&mut VariantWriter>);
        #[cxx_name = "startArray"]
        fn start_array(self: Pin<&mut VariantWriter>, count: usize);
        #[cxx_name = "endArray"]
        fn end_array(self: Pin<&mut VariantWriter>);
        #[cxx_name = "startMap"]
        fn start_map(self: Pin<&mut VariantWriter>);
        #[cxx_name = "endMap"]
        fn end_map(self: Pin<&mut VariantWriter>);
        fn clear(self: Pin<&mut VariantWriter>);

        type CompositorSink;

        #[cxx_name = "hyprlandDirectoryChanged"]
        fn hyprland_directory_changed(self: &CompositorSink);
        #[cxx_name = "nameChanged"]
        fn name_changed(self: &CompositorSink);
        #[cxx_name = "optionsChanged"]
        fn options_changed(self: &CompositorSink);
        #[cxx_name = "keyboardLayoutsChanged"]
        fn keyboard_layouts_changed(self: &CompositorSink);

        type FileSystemSink;

        fn changed(self: &FileSystemSink, key: &str, paths: &[String]);
    }

    // --- QML TYPES ---

    // -- Compositor --

    #[derive(Clone, PartialEq)]
    struct CompositorOptions {
        radius: i32,
        #[cxx_name = "roundingPower"]
        rounding_power: f64,
        #[cxx_name = "gapTop"]
        gap_top: i32,
        #[cxx_name = "gapRight"]
        gap_right: i32,
        #[cxx_name = "gapBottom"]
        gap_bottom: i32,
        #[cxx_name = "gapLeft"]
        gap_left: i32,
        #[cxx_name = "borderSize"]
        border_size: i32,
    }

    #[derive(Clone, PartialEq)]
    struct CompositorKeyboardLayouts {
        codes: Vec<String>,
        #[cxx_name = "activeIndex"]
        active_index: i32,
    }

    extern "Rust" {
        type Compositor;

        #[Self = "Compositor"]
        fn create(sink: UniquePtr<CompositorSink>) -> Box<Compositor>;
        #[cxx_name = "hyprlandDirectory"]
        fn hyprland_directory(self: &Compositor) -> String;
        #[cxx_name = "setHyprlandDirectory"]
        fn set_hyprland_directory(self: &Compositor, directory: &str);
        fn name(self: &Compositor) -> String;
        fn options(self: &Compositor) -> CompositorOptions;
        #[cxx_name = "keyboardLayouts"]
        fn keyboard_layouts(self: &Compositor) -> CompositorKeyboardLayouts;
        #[cxx_name = "nextKeyboardLayout"]
        fn next_keyboard_layout(self: &Compositor);
        #[cxx_name = "setLayerBlur"]
        fn set_layer_blur(self: &Compositor, layer_namespace: &str, blur: bool, ignore_alpha: f64);
    }

    // -- FileSystem --

    struct FileSystemRead {
        ok: bool,
        missing: bool,
        text: String,
        reason: String,
    }

    struct FileSystemWrite {
        ok: bool,
        reason: String,
    }

    extern "Rust" {
        type FileSystem;

        #[Self = "FileSystem"]
        fn create(sink: UniquePtr<FileSystemSink>) -> Box<FileSystem>;
        fn watch(self: &FileSystem, key: &str, paths: Vec<String>, compare_content: bool);
        fn unwatch(self: &FileSystem, key: &str);
        #[Self = "FileSystem"]
        fn directories(path: &str) -> Vec<String>;
        #[Self = "FileSystem"]
        fn files(path: &str) -> Vec<String>;
        #[Self = "FileSystem"]
        fn read(path: &str) -> FileSystemRead;
        #[Self = "FileSystem"]
        fn write(path: &str, text: &str) -> FileSystemWrite;
        #[Self = "FileSystem"]
        fn remove(path: &str) -> bool;
        #[Self = "FileSystem"]
        fn rename(path: &str, new_path: &str) -> bool;
        #[Self = "FileSystem"]
        #[cxx_name = "removeDirectory"]
        fn remove_directory(path: &str) -> bool;
        #[Self = "FileSystem"]
        #[cxx_name = "isFile"]
        fn is_file(path: &str) -> bool;
    }

    // -- Json --

    struct JsonRead {
        ok: bool,
        #[cxx_name = "errorLine"]
        error_line: usize,
        reason: String,
    }

    extern "Rust" {
        type Json;

        #[Self = "Json"]
        fn read(text: &str, value: Pin<&mut VariantWriter>) -> JsonRead;
    }

    // -- Symbols --

    struct SymbolsAxis {
        tag: String,
        value: f64,
    }

    struct SymbolsOutline {
        ok: bool,
        missing: bool,
        path: String,
        reason: String,
    }

    extern "Rust" {
        type Symbols;

        #[Self = "Symbols"]
        fn create() -> Box<Symbols>;
        fn outline(
            self: &mut Symbols,
            family: &str,
            name: &str,
            axes: Vec<SymbolsAxis>,
            size: f64,
        ) -> SymbolsOutline;
    }

    // -- SysInfo --

    extern "Rust" {
        type SysInfo;

        #[Self = "SysInfo"]
        #[cxx_name = "productType"]
        fn product_type() -> String;
        #[Self = "SysInfo"]
        #[cxx_name = "machineHostName"]
        fn machine_host_name() -> String;
    }

    // -- Toml --

    struct TomlKeyLine {
        key: String,
        line: usize,
    }

    struct TomlRead {
        ok: bool,
        #[cxx_name = "errorLine"]
        error_line: usize,
        reason: String,
        lines: Vec<TomlKeyLine>,
    }

    extern "Rust" {
        type Toml;

        #[Self = "Toml"]
        fn read(text: &str, value: Pin<&mut VariantWriter>) -> TomlRead;
    }
}

// --- PLUGIN ---

// #Hack rustc exports only Rust's own symbols from a cdylib, so Qt's two
// plugin functions are renamed in the bridge (build.rs) and exported here.
// Goes once rustc can export a linked library's symbol.

// QPluginMetaData in qplugin.h.
#[repr(C)]
pub struct PluginMetaData {
    data: *const c_void,
    size: usize,
}

unsafe extern "C" {
    fn lonerism_plugin_instance() -> *mut c_void;
    fn lonerism_plugin_metadata() -> PluginMetaData;
}

#[unsafe(no_mangle)]
pub extern "C" fn qt_plugin_instance() -> *mut c_void {
    unsafe { lonerism_plugin_instance() }
}

#[unsafe(no_mangle)]
pub extern "C" fn qt_plugin_query_metadata_v2() -> PluginMetaData {
    unsafe { lonerism_plugin_metadata() }
}
