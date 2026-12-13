use std::env;
use std::os::unix::fs::PermissionsExt;
use std::path::{Path, PathBuf};
use std::process::Command;

use crate::Problem;
use crate::repo::Repo;

pub struct Run {
    pub success: bool,
    pub stdout: String,
    pub stderr: String,
}

impl Run {
    pub fn log(&self) -> String {
        format!("{}{}", self.stdout, self.stderr)
    }
}

pub fn run(command: &mut Command) -> Result<Run, String> {
    let output = command.output().map_err(|error| {
        format!(
            "cannot run {}: {error}",
            command.get_program().to_string_lossy()
        )
    })?;
    Ok(Run {
        success: output.status.success(),
        stdout: String::from_utf8_lossy(&output.stdout).into_owned(),
        stderr: String::from_utf8_lossy(&output.stderr).into_owned(),
    })
}

pub fn require(program: &str, package: &str) -> Result<(), String> {
    match find(program) {
        Some(_) => Ok(()),
        None => Err(format!("{program} not found, install {package}")),
    }
}

fn find(program: &str) -> Option<PathBuf> {
    env::split_paths(&env::var_os("PATH")?)
        .map(|directory| directory.join(program))
        .find(|path| is_executable(path))
}

fn is_executable(path: &Path) -> bool {
    path.metadata()
        .is_ok_and(|metadata| metadata.is_file() && metadata.permissions().mode() & 0o111 != 0)
}

// Qt 5's qmlformat and qmllint can come first on PATH.
pub fn qt6(tool: &str) -> Result<PathBuf, String> {
    let candidates = [
        find(&format!("{tool}6")),
        Some(PathBuf::from(format!("/usr/lib/qt6/bin/{tool}"))),
        find(tool),
    ];
    let version = format!("{tool} 6.");
    for candidate in candidates.into_iter().flatten() {
        if !is_executable(&candidate) {
            continue;
        }
        let Ok(run) = run(Command::new(&candidate).arg("--version")) else {
            continue;
        };
        if run.stdout.lines().any(|line| line.starts_with(&version)) {
            return Ok(candidate);
        }
    }
    Err(format!("{tool} of Qt 6 not found, install Qt Declarative"))
}

pub fn qsb() -> Result<PathBuf, String> {
    find("qsb")
        .or_else(|| find("qsb6"))
        .or_else(|| Some(PathBuf::from("/usr/lib/qt6/bin/qsb")).filter(|path| is_executable(path)))
        .ok_or_else(|| "qsb not found, install Qt Shader Tools".to_string())
}

pub fn cargo(repo: &Repo) -> Command {
    repo.command(env::var_os("CARGO").unwrap_or_else(|| "cargo".into()))
}

// The import directory that holds `module`, such as Quickshell: the ones in
// QML2_IMPORT_PATH and QML_IMPORT_PATH, then Qt's own.
pub fn qml_import_directory(module: &str) -> Result<PathBuf, String> {
    let mut directories: Vec<PathBuf> = ["QML2_IMPORT_PATH", "QML_IMPORT_PATH"]
        .into_iter()
        .filter_map(env::var_os)
        .flat_map(|paths| env::split_paths(&paths).collect::<Vec<_>>())
        .collect();
    directories.extend(qt6_qml_directory());
    let relative = module.replace('.', "/");
    directories
        .into_iter()
        .find(|directory| directory.join(&relative).join("qmldir").is_file())
        .ok_or_else(|| format!("the QML module {module} not found, install it"))
}

fn qt6_qml_directory() -> Option<PathBuf> {
    let candidates = [
        find("qtpaths6"),
        Some(PathBuf::from("/usr/lib/qt6/bin/qtpaths6")),
        find("qtpaths"),
    ];
    for candidate in candidates.into_iter().flatten() {
        if !is_executable(&candidate) {
            continue;
        }
        let query = |variable: &str| {
            run(Command::new(&candidate).args(["--query", variable]))
                .ok()
                .filter(|run| run.success)
                .map(|run| run.stdout.trim().to_string())
        };
        if query("QT_VERSION").is_some_and(|version| version.starts_with("6.")) {
            return query("QT_INSTALL_QML").map(PathBuf::from);
        }
    }
    None
}

// Lines shaped `path:line[:column]: message [rule]`; other lines are skipped.
pub fn gnu_problems(repo: &Repo, text: &str, program: &str, severities: &[&str]) -> Vec<Problem> {
    text.lines()
        .filter_map(|line| gnu_problem(line, program, severities))
        .map(|mut problem| {
            problem.path = problem.path.map(|path| repo.relative(&path));
            problem
        })
        .collect()
}

fn gnu_problem(line: &str, program: &str, severities: &[&str]) -> Option<Problem> {
    let (path, rest) = line.split_once(':')?;
    let (line_number, rest) = rest.split_once(':')?;
    let line_number = line_number.parse().ok()?;
    let (column, rest) = match rest.split_once(':') {
        Some((column, after)) if column.parse::<u64>().is_ok() => (column.parse().ok(), after),
        _ => (None, rest),
    };
    let mut message = rest.trim_start();
    if !severities.is_empty() {
        let (severity, after) = message.split_once(": ")?;
        if !severities.contains(&severity) {
            return None;
        }
        message = after;
    }
    let (message, source) = match message
        .strip_suffix(']')
        .and_then(|text| text.rsplit_once(" ["))
    {
        Some((message, rule)) => (message, format!("{program} {rule}")),
        None => (message, program.to_string()),
    };
    if path.is_empty() || message.is_empty() {
        return None;
    }
    Some(Problem {
        path: Some(path.to_string()),
        line: Some(line_number),
        column,
        message: message.to_string(),
        source,
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn reads_a_line_with_severity_and_rule() {
        let problem = gnu_problem(
            "shell/plugin/Bridge.cpp:12:5: error: code should be clang-formatted [-Wclang-format-violations]",
            "clang-format",
            &["error"],
        )
        .unwrap();
        assert_eq!(problem.path.as_deref(), Some("shell/plugin/Bridge.cpp"));
        assert_eq!(problem.line, Some(12));
        assert_eq!(problem.column, Some(5));
        assert_eq!(problem.message, "code should be clang-formatted");
        assert_eq!(problem.source, "clang-format -Wclang-format-violations");
    }

    #[test]
    fn reads_a_line_without_severity() {
        let problem = gnu_problem(
            ".github/workflows/lint.yml:3:1: unexpected key \"job\" [syntax-check]",
            "actionlint",
            &[],
        )
        .unwrap();
        assert_eq!(problem.message, "unexpected key \"job\"");
        assert_eq!(problem.source, "actionlint syntax-check");
    }

    #[test]
    fn reads_a_line_without_column() {
        let problem =
            gnu_problem("a.sh:4: warning: quote this", "shellcheck", &["warning"]).unwrap();
        assert_eq!(problem.line, Some(4));
        assert_eq!(problem.column, None);
        assert_eq!(problem.message, "quote this");
    }

    #[test]
    fn leaves_out_other_lines() {
        assert!(gnu_problem("error: could not compile `x`", "clippy", &["error"]).is_none());
        assert!(gnu_problem("a.cpp:1:2: note: declared here", "clang-tidy", &["error"]).is_none());
        assert!(gnu_problem("    int x;", "clang-format", &["error"]).is_none());
    }
}
