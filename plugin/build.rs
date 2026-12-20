use std::env;
use std::fs;
use std::path::PathBuf;
use std::process::Command;
use std::sync::Arc;

use cc::compile_commands::{CompileCommandCollector, json_compilation_database};

const TYPES: &[&str] = &["Bridge"];

const INCLUDE_DIRS: &[&str] = &["."];

const PACKAGES: &[&str] = &["Qt6Core >= 6.7", "Qt6Qml >= 6.7"];

const WARNINGS: &[&str] = &[
    "-Wall",
    "-Wextra",
    "-Wpedantic",
    "-Wshadow",
    "-Wconversion",
    "-Wold-style-cast",
    "-Wnull-dereference",
    "-Wdouble-promotion",
    "-Wformat=2",
    "-Wfloat-equal",
    "-Woverloaded-virtual",
    "-Wsign-conversion",
    "-Wredundant-decls",
    "-Wswitch",
    "-Wunreachable-code",
    "-Werror",
];

const MODULE: &str = "Lonerism";
const TYPE_INFO: &str = "lonerism_plugin.qmltypes";

fn main() {
    let root = PathBuf::from(env::var("CARGO_MANIFEST_DIR").expect("CARGO_MANIFEST_DIR"));
    let out = PathBuf::from(env::var("OUT_DIR").expect("OUT_DIR"));
    let release = env::var("PROFILE").expect("PROFILE") == "release";

    let moc = PathBuf::from(pkg_config_variable("Qt6Core", "libexecdir")).join("moc");
    let qmltyperegistrar =
        PathBuf::from(pkg_config_variable("Qt6Qml", "libexecdir")).join("qmltyperegistrar");

    let mut defines = vec![
        "-DQT_DEPRECATED_WARNINGS".to_string(),
        "-DQT_PLUGIN".to_string(),
        // The other half of the #Hack in src/bridge.rs.
        "-Dqt_plugin_instance=lonerism_plugin_instance".to_string(),
        "-Dqt_plugin_query_metadata_v2=lonerism_plugin_metadata".to_string(),
    ];
    if release {
        defines.push("-DQT_NO_DEBUG".to_string());
        defines.push("-DNDEBUG".to_string());
    }
    let package_includes = pkg_config("--cflags-only-I");
    let package_flags = pkg_config("--cflags-only-other");

    let mut build = cxx_build::bridge("src/bridge.rs");
    build
        .cpp(true)
        .std("gnu++20")
        .warnings(false)
        .extra_warnings(false);
    for directory in INCLUDE_DIRS {
        build.include(root.join(directory));
    }
    for flag in &package_includes {
        build.flag("-isystem").flag(flag.trim_start_matches("-I"));
    }
    for flag in &defines {
        build.flag(flag);
    }
    for flag in &package_flags {
        build.flag(flag);
    }
    for flag in WARNINGS {
        build.flag(flag);
    }
    // Qt's CMake package adds these too.
    let compiler = build.get_compiler();
    if compiler.is_like_clang() {
        build.flag("-fno-direct-access-external-data");
    } else if compiler.is_like_gnu() {
        build.flag("-mno-direct-extern-access");
    }

    // moc needs the compiler's predefined macros to read Qt's headers.
    let predefs = out.join("moc_predefs.h");
    let macros = output(Command::new(compiler.path()).args([
        "-std=gnu++20",
        "-w",
        "-dM",
        "-E",
        "-x",
        "c++",
        "/dev/null",
    ]));
    fs::write(&predefs, macros).expect("write moc_predefs.h");

    let mut moc_arguments = vec![
        format!("--include={}", predefs.display()),
        format!("-Muri={MODULE}"),
        "--output-json".to_string(),
    ];
    for directory in INCLUDE_DIRS {
        moc_arguments.push(format!("-I{}", root.join(directory).display()));
    }
    moc_arguments.extend(package_includes.iter().cloned());
    moc_arguments.extend(defines.iter().cloned());
    moc_arguments.extend(
        package_flags
            .iter()
            .filter(|flag| flag.starts_with("-D"))
            .cloned(),
    );

    let mut moc_files = Vec::new();
    for name in TYPES {
        let header = root.join(format!("{name}.h"));
        let source = root.join(format!("{name}.cpp"));
        let moc_source = out.join(format!("moc_{}.cpp", name.replace('/', "_")));
        run(Command::new(&moc)
            .args(&moc_arguments)
            .arg(&header)
            .arg("-o")
            .arg(&moc_source));
        build.file(&source).file(&moc_source);
        moc_files.push(moc_source);
        println!("cargo:rerun-if-changed={}", header.display());
        println!("cargo:rerun-if-changed={}", source.display());
    }

    let metatypes = out.join("metatypes.json");
    let moc_metatypes = moc_files
        .iter()
        .map(|file| format!("{}.json", file.display()));
    run(Command::new(&moc)
        .arg("--collect-json")
        .arg("-o")
        .arg(&metatypes)
        .args(moc_metatypes));
    let registrations = out.join("qmltyperegistrations.cpp");
    run(Command::new(&qmltyperegistrar)
        .arg(format!(
            "--generate-qmltypes={}",
            out.join(TYPE_INFO).display()
        ))
        .arg(format!("--import-name={MODULE}"))
        .arg(format!("--foreign-types={}", foreign_types().join(",")))
        .args(["--major-version=1", "--minor-version=0", "-o"])
        .arg(&registrations)
        .arg(&metatypes));
    build.file(&registrations);

    let qmldir = format!(
        "module {MODULE}\n\
         plugin lonerism_plugin\n\
         classname LonerismPlugin\n\
         typeinfo {TYPE_INFO}\n"
    );
    fs::write(out.join("qmldir"), qmldir).expect("write qmldir");

    let (collector, commands) = CompileCommandCollector::new();
    build.message_logger(Some(Arc::new(collector)));
    build.compile("bridge");
    let compile_commands = json_compilation_database(commands).to_string();
    fs::write(out.join("compile_commands.json"), compile_commands)
        .expect("write compile_commands.json");

    for flag in pkg_config("--libs-only-L") {
        println!(
            "cargo:rustc-link-search=native={}",
            flag.trim_start_matches("-L")
        );
    }
    for flag in pkg_config("--libs-only-l") {
        println!(
            "cargo:rustc-link-lib=dylib={}",
            flag.trim_start_matches("-l")
        );
    }
    for flag in pkg_config("--libs-only-other") {
        println!("cargo:rustc-cdylib-link-arg={flag}");
    }
    println!("cargo:rerun-if-env-changed=PKG_CONFIG_PATH");
}

// Qt's descriptions of its own types, which qmltyperegistrar needs.
fn foreign_types() -> Vec<String> {
    let mut files = Vec::new();
    for package in ["Qt6Core", "Qt6Qml"] {
        let name = format!("{}_metatypes.json", package.to_lowercase());
        let mut file = PathBuf::from(pkg_config_variable(package, "prefix"))
            .join("metatypes")
            .join(&name);
        if !file.is_file() {
            file = qt_arch_data().join("metatypes").join(&name);
        }
        assert!(file.is_file(), "{name} not found");
        files.push(file.display().to_string());
    }
    files
}

fn qt_arch_data() -> PathBuf {
    let qtpaths = PathBuf::from(pkg_config_variable("Qt6Core", "bindir")).join("qtpaths");
    PathBuf::from(output(
        Command::new(qtpaths).args(["--query", "QT_INSTALL_ARCHDATA"]),
    ))
}

fn pkg_config(option: &str) -> Vec<String> {
    let words = output(Command::new("pkg-config").arg(option).args(PACKAGES));
    words.split_whitespace().map(String::from).collect()
}

fn pkg_config_variable(package: &str, variable: &str) -> String {
    output(
        Command::new("pkg-config")
            .arg(format!("--variable={variable}"))
            .arg(package),
    )
}

fn run(command: &mut Command) {
    let status = command
        .status()
        .unwrap_or_else(|error| panic!("{command:?}: {error}"));
    assert!(status.success(), "{command:?} failed with {status}");
}

fn output(command: &mut Command) -> String {
    let result = command
        .output()
        .unwrap_or_else(|error| panic!("{command:?}: {error}"));
    assert!(
        result.status.success(),
        "{command:?} failed with {}",
        result.status
    );
    String::from_utf8(result.stdout)
        .expect("UTF-8 output")
        .trim()
        .to_string()
}
