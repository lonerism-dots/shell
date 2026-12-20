use std::env;
use std::fs;
use std::os::unix::fs::{DirBuilderExt, symlink};
use std::path::Path;

use serde_json::Value;

use crate::artifacts::{self, Build};
use crate::programs;
use crate::repo::{Repo, TempDir};
use crate::{Findings, Problem};

const RESULT: &str = "INFO qml: LONERISM_QML_TEST ";

pub fn test(repo: &Repo) -> Result<Findings, String> {
    let files = repo.files(&["tests/auto"])?;
    let tests: Vec<&str> = files
        .iter()
        .map(String::as_str)
        .filter(|file| {
            Path::new(file)
                .file_name()
                .and_then(|name| name.to_str())
                .is_some_and(|name| name.starts_with("tst_") && name.ends_with(".qml"))
        })
        .collect();
    if tests.is_empty() {
        return Err("no tst_*.qml files in tests/auto".to_string());
    }

    programs::require("qs", "quickshell")?;
    programs::require("timeout", "coreutils")?;
    let plugin = match artifacts::build_plugin(repo, false, false)? {
        Build::Built(plugin) => plugin,
        Build::Failed(findings) => return Ok(findings),
    };
    let scratch = TempDir::new(repo)?;
    let imports = scratch.path().join("imports");
    let shell = scratch.path().join("shell");
    artifacts::place_plugin(&plugin, &imports)?;
    artifacts::place_qml_tree(repo, &imports)?;
    copy(repo, "tests/shared/shell.qml", &shell.join("shell.qml"))?;
    for file in &files {
        copy(repo, file, &shell.join(file))?;
    }
    for file in repo.files(&["tests/shared"])? {
        if let Some(name) = file.strip_prefix("tests/shared/")
            && name != "shell.qml"
        {
            copy(repo, &file, &imports.join("LonerismTest").join(name))?;
        }
    }
    let assets = shell.join("assets");
    symlink(imports.join("qs/assets"), &assets)
        .map_err(|error| format!("cannot link {}: {error}", assets.display()))?;
    let defaults = "default/lonerism/config.toml";
    copy(repo, defaults, &scratch.path().join(defaults))?;

    let mut findings = Findings::default();
    for (index, file) in tests.into_iter().enumerate() {
        let run = run_test(
            repo,
            &shell,
            &imports,
            &scratch.path().join(index.to_string()),
            file,
        )?;
        findings.log.push_str(&format!("{file}\n{}", run.log()));
        if let Err(message) = result(&run) {
            findings
                .problems
                .push(Problem::in_file(file, &message, "QtTest"));
        }
    }
    Ok(findings)
}

fn copy(repo: &Repo, file: &str, target: &Path) -> Result<(), String> {
    if let Some(directory) = target.parent() {
        fs::create_dir_all(directory)
            .map_err(|error| format!("cannot create {}: {error}", directory.display()))?;
    }
    fs::copy(repo.path(file), target)
        .map_err(|error| format!("cannot copy {file} to {}: {error}", target.display()))?;
    Ok(())
}

fn run_test(
    repo: &Repo,
    shell: &Path,
    imports: &Path,
    directory: &Path,
    file: &str,
) -> Result<programs::Run, String> {
    let mut command = repo.command("timeout");
    command
        .args([
            "--verbose",
            "--kill-after=5s",
            "30s",
            "qs",
            "--no-color",
            "--path",
        ])
        .arg(shell.join("shell.qml"))
        .current_dir(directory)
        .env_clear()
        .env("PATH", env::var_os("PATH").unwrap_or_default())
        .env("LANG", "C.UTF-8")
        .env("QT_QPA_PLATFORM", "offscreen")
        .env("QT_QUICK_BACKEND", "software")
        .env("QML_IMPORT_PATH", imports)
        .env("LONERISM_QML_TEST_FILE", file)
        .env(
            "DBUS_SESSION_BUS_ADDRESS",
            format!("unix:path={}/runtime/session-bus", directory.display()),
        )
        .env(
            "DBUS_SYSTEM_BUS_ADDRESS",
            format!("unix:path={}/runtime/system-bus", directory.display()),
        );

    for (variable, name) in [
        ("HOME", "home"),
        ("TMPDIR", "tmp"),
        ("XDG_CACHE_HOME", "cache"),
        ("XDG_CONFIG_HOME", "config"),
        ("XDG_CONFIG_DIRS", "config-dirs"),
        ("XDG_DATA_HOME", "data"),
        ("XDG_DATA_DIRS", "data-dirs"),
        ("XDG_RUNTIME_DIR", "runtime"),
        ("XDG_STATE_HOME", "state"),
    ] {
        let path = directory.join(name);
        fs::DirBuilder::new()
            .recursive(true)
            .mode(0o700)
            .create(&path)
            .map_err(|error| format!("cannot create {}: {error}", path.display()))?;
        command.env(variable, path);
    }

    let fixture = Path::new(file).with_extension("toml");
    if repo.path(&fixture).is_file() {
        let fixture = fixture.to_str().ok_or("test fixture path is not UTF-8")?;
        copy(
            repo,
            fixture,
            &directory.join("config/lonerism/config.toml"),
        )?;
    }
    programs::run(&mut command)
}

fn result(run: &programs::Run) -> Result<(), String> {
    if !run.success {
        return Err("Quickshell did not exit successfully".to_string());
    }
    let mut results = run
        .stdout
        .lines()
        .chain(run.stderr.lines())
        .filter_map(|line| line.trim_start().strip_prefix(RESULT));
    let record = results
        .next()
        .ok_or("Quickshell reported no QtTest result")?;
    if results.next().is_some() {
        return Err("Quickshell reported more than one QtTest result".to_string());
    }
    let report: Value =
        serde_json::from_str(record).map_err(|error| format!("invalid QtTest result: {error}"))?;
    let invalid = "invalid QtTest result";
    let executed = report["executed"].as_u64().ok_or(invalid)?;
    let failures = report["failed"].as_array().ok_or(invalid)?;
    let failed: Vec<&str> = failures
        .iter()
        .map(|name| name.as_str().ok_or(invalid))
        .collect::<Result<_, _>>()?;
    if !failed.is_empty() {
        return Err(format!("failed: {}", failed.join(", ")));
    }
    if executed == 0 {
        return Err("no test functions ran".to_string());
    }
    Ok(())
}
