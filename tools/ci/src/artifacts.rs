use std::fs;
use std::path::{Path, PathBuf};
use std::process::Stdio;

use crate::programs::{self, Run};
use crate::repo::{self, Repo};
use crate::{Findings, Problem};

pub struct Plugin {
    // Holds qmldir, lonerism_plugin.qmltypes and compile_commands.json.
    pub out_dir: PathBuf,
    pub library: PathBuf,
}

pub enum Build {
    Built(Plugin),
    Failed(Findings),
}

// With `progress`, cargo's progress and the compiler's messages go to the
// terminal as they come.
pub fn build_plugin(repo: &Repo, release: bool, progress: bool) -> Result<Build, String> {
    let mut command = programs::cargo(repo);
    command.args([
        "build",
        "--locked",
        "--package",
        "lonerism-plugin",
        "--message-format=json-render-diagnostics",
    ]);
    if release {
        command.arg("--release");
    }
    if progress {
        command.stderr(Stdio::inherit());
    }
    let run = programs::run(&mut command)?;
    if !run.success {
        let problem = Problem::general("the plugin does not build", "cargo build");
        let mut findings = Findings::of(&run, vec![problem]);
        // Cargo's messages are JSON on stdout, the compiler's are on stderr.
        findings.log = run.stderr;
        return Ok(Build::Failed(findings));
    }
    let mut out_dir = None;
    let mut library = None;
    for line in run.stdout.lines() {
        let Ok(message) = serde_json::from_str::<serde_json::Value>(line) else {
            continue;
        };
        let package = message["package_id"].as_str().unwrap_or_default();
        match message["reason"].as_str() {
            Some("build-script-executed") if package.contains("#lonerism-plugin@") => {
                out_dir = message["out_dir"].as_str().map(PathBuf::from);
            }
            Some("compiler-artifact") if message["target"]["name"] == "lonerism_plugin" => {
                library = message["filenames"][0].as_str().map(PathBuf::from);
            }
            _ => {}
        }
    }
    match (out_dir, library) {
        (Some(out_dir), Some(library)) => Ok(Build::Built(Plugin { out_dir, library })),
        _ => Err("cargo reported no plugin".to_string()),
    }
}

pub fn place_plugin(plugin: &Plugin, imports: &Path) -> Result<(), String> {
    let module = imports.join("Lonerism");
    copy_into(&plugin.library, &module)?;
    copy_into(&plugin.out_dir.join("qmldir"), &module)?;
    copy_into(&plugin.out_dir.join("lonerism_plugin.qmltypes"), &module)
}

// The plugin where the shell imports it from, and its compile_commands.json
// where shell/plugin/.clangd reads it.
pub fn install_plugin(repo: &Repo, release: bool) -> Result<String, String> {
    let plugin = match build_plugin(repo, release, true)? {
        Build::Built(plugin) => plugin,
        Build::Failed(_) => return Err("the plugin does not build".to_string()),
    };
    remove(&repo.path("bin/qml/Lonerism"))?;
    place_plugin(&plugin, &repo.path("bin/qml"))?;
    copy_into(
        &plugin.out_dir.join("compile_commands.json"),
        &repo.path(".cache/plugin"),
    )?;
    Ok("built bin/qml/Lonerism\n".to_string())
}

// The modules Quickshell makes of shell/: shell/ is qs, and each directory
// under it that holds QML is qs.<path>.
pub fn place_qml_tree(repo: &Repo, target: &Path) -> Result<(), String> {
    let mut resources = Vec::new();
    place_module(
        &repo.path("shell"),
        &target.join("qs"),
        "qs",
        &mut resources,
    )?;
    // Components reach their shaders through ../assets, as in the shell.
    copy_tree(&repo.path("shell/assets"), &target.join("qs/assets"))?;
    // qmlls ties a source file to its module only through a resource file in
    // its build directory that lists the module's qmldir too.
    let mut qrc = String::from("<!DOCTYPE RCC>\n<RCC version=\"1.0\">\n<qresource prefix=\"/\">\n");
    for (file, source) in resources {
        let alias = file.strip_prefix(target).unwrap_or(&file);
        qrc.push_str(&format!(
            "    <file alias=\"{}\">{}</file>\n",
            escape_xml(&alias.to_string_lossy()),
            escape_xml(&source.to_string_lossy())
        ));
    }
    qrc.push_str("</qresource>\n</RCC>\n");
    write(&target.join("sources.qrc"), &qrc)
}

pub fn build_qml_tree(repo: &Repo) -> Result<String, String> {
    let target = repo.path(".cache/qml-vfs");
    remove(&target)?;
    place_qml_tree(repo, &target)?;
    Ok(format!("{}\n", target.display()))
}

fn place_module(
    source: &Path,
    target: &Path,
    module: &str,
    resources: &mut Vec<(PathBuf, PathBuf)>,
) -> Result<(), String> {
    let mut entries: Vec<PathBuf> = fs::read_dir(source)
        .map_err(|error| format!("cannot read {}: {error}", source.display()))?
        .flatten()
        .map(|entry| entry.path())
        .collect();
    entries.sort();
    fs::create_dir_all(target)
        .map_err(|error| format!("cannot create {}: {error}", target.display()))?;
    let mut types = Vec::new();
    for path in entries {
        let name = path
            .file_name()
            .unwrap_or_default()
            .to_string_lossy()
            .into_owned();
        if name.starts_with('.') {
            continue;
        }
        if path.is_dir() {
            if name != "bin" && !repo::files_under(&path, "qml").is_empty() {
                let submodule = format!("{module}.{name}");
                place_module(&path, &target.join(&name), &submodule, resources)?;
            }
            continue;
        }
        let Some(extension) = path
            .extension()
            .filter(|found| *found == "qml" || *found == "js")
        else {
            continue;
        };
        copy_into(&path, target)?;
        resources.push((target.join(&name), path.clone()));
        let type_name = name.trim_end_matches(".qml");
        if extension == "qml" && type_name.starts_with(char::is_uppercase) {
            let text = fs::read_to_string(&path)
                .map_err(|error| format!("cannot read {}: {error}", path.display()))?;
            let singleton = text
                .lines()
                .any(|line| line.starts_with("pragma Singleton"));
            let kind = if singleton { "singleton " } else { "" };
            types.push((
                type_name.to_string(),
                format!("{kind}{type_name} 1.0 {name}"),
            ));
        }
    }
    // Sorted without regard to case, as Quickshell writes them.
    types.sort_by_key(|(name, line)| (name.to_ascii_uppercase(), line.clone()));
    let mut qmldir = format!("module {module}\n");
    for (_, line) in types {
        qmldir.push_str(&line);
        qmldir.push('\n');
    }
    let qmldir_path = target.join("qmldir");
    write(&qmldir_path, &qmldir)?;
    resources.push((qmldir_path.clone(), qmldir_path));
    Ok(())
}

const SHADER_TARGETS: [&str; 6] = ["--glsl", "100 es,120,150", "--hlsl", "50", "--msl", "12"];

pub fn compile_shader(
    repo: &Repo,
    qsb: &Path,
    source: &Path,
    output: &Path,
) -> Result<Run, String> {
    programs::run(
        repo.command(qsb)
            .args(SHADER_TARGETS)
            .arg("-o")
            .arg(output)
            .arg(source),
    )
}

pub fn build_shaders(repo: &Repo) -> Result<String, String> {
    let qsb = programs::qsb()?;
    let mut built = String::new();
    for source in repo::files_under(&repo.path("shell"), "frag") {
        let output = PathBuf::from(format!("{}.qsb", source.display()));
        let name = repo.relative(&output.to_string_lossy());
        let run = compile_shader(repo, &qsb, &source, &output)?;
        if !run.success {
            return Err(format!("{name} does not build\n{}", run.log().trim_end()));
        }
        built.push_str(&format!("built {name}\n"));
    }
    Ok(built)
}

pub fn copy_into(file: &Path, directory: &Path) -> Result<(), String> {
    fs::create_dir_all(directory)
        .map_err(|error| format!("cannot create {}: {error}", directory.display()))?;
    fs::copy(file, directory.join(file.file_name().unwrap_or_default()))
        .map(|_| ())
        .map_err(|error| format!("cannot copy {}: {error}", file.display()))
}

fn copy_tree(source: &Path, target: &Path) -> Result<(), String> {
    for entry in fs::read_dir(source)
        .map_err(|error| format!("cannot read {}: {error}", source.display()))?
        .flatten()
    {
        let path = entry.path();
        if path.is_dir() {
            copy_tree(&path, &target.join(entry.file_name()))?;
        } else {
            copy_into(&path, target)?;
        }
    }
    Ok(())
}

fn remove(directory: &Path) -> Result<(), String> {
    match fs::remove_dir_all(directory) {
        Err(error) if error.kind() != std::io::ErrorKind::NotFound => {
            Err(format!("cannot remove {}: {error}", directory.display()))
        }
        _ => Ok(()),
    }
}

fn write(path: &Path, text: &str) -> Result<(), String> {
    fs::write(path, text).map_err(|error| format!("cannot write {}: {error}", path.display()))
}

fn escape_xml(text: &str) -> String {
    text.replace('&', "&amp;")
        .replace('<', "&lt;")
        .replace('>', "&gt;")
        .replace('"', "&quot;")
}
