mod artifacts;
mod checks {
    pub mod cpp;
    pub mod qml;
    pub mod qml_tests;
    pub mod rust;
    pub mod scripts;
    pub mod shaders;
    pub mod workflows;
}
mod programs;
mod repo;

use std::process::ExitCode;

use crate::checks::{cpp, qml, qml_tests, rust, scripts, shaders, workflows};
use crate::repo::Repo;

#[derive(Default)]
pub struct Findings {
    pub problems: Vec<Problem>,
    pub fixes: Vec<String>,
    pub log: String,
    pub failed: bool,
}

impl Findings {
    pub fn of(run: &programs::Run, problems: Vec<Problem>) -> Findings {
        Findings {
            problems,
            fixes: Vec::new(),
            log: run.log(),
            failed: !run.success,
        }
    }

    pub fn passed(&self) -> bool {
        !self.failed && self.problems.is_empty()
    }

    fn merge(&mut self, other: Findings) {
        self.problems.extend(other.problems);
        self.fixes.extend(other.fixes);
        self.log.push_str(&other.log);
        self.failed |= other.failed;
    }
}

pub struct Problem {
    // Relative to the root.
    pub path: Option<String>,
    pub line: Option<u64>,
    pub column: Option<u64>,
    pub message: String,
    pub source: String,
}

impl Problem {
    pub fn in_file(path: &str, message: &str, source: &str) -> Problem {
        Problem {
            path: Some(path.to_string()),
            line: None,
            column: None,
            message: message.to_string(),
            source: source.to_string(),
        }
    }

    pub fn general(message: &str, source: &str) -> Problem {
        Problem {
            path: None,
            line: None,
            column: None,
            message: message.to_string(),
            source: source.to_string(),
        }
    }
}

fn gnu_line(problem: &Problem) -> String {
    let location = match (&problem.path, problem.line, problem.column) {
        (Some(path), Some(line), Some(column)) => format!("{path}:{line}:{column}"),
        (Some(path), Some(line), None) => format!("{path}:{line}"),
        (Some(path), None, _) => path.clone(),
        (None, ..) => "cargo ci".to_string(),
    };
    format!("{location}: {} [{}]", problem.message, problem.source)
}

// In a workflow command `%` starts an escape, a line break ends the command,
// and `,` and `:` end a property.
fn annotation(check: &str, problem: &Problem) -> String {
    let mut properties = Vec::new();
    if let Some(path) = &problem.path {
        properties.push(format!("file={}", escape_property(path)));
    }
    if let Some(line) = problem.line {
        properties.push(format!("line={line}"));
    }
    if let Some(column) = problem.column {
        properties.push(format!("col={column}"));
    }
    properties.push(format!("title={}", escape_property(check)));
    let message = format!("{} [{}]", problem.message, problem.source);
    format!(
        "::error {}::{}",
        properties.join(","),
        escape_data(&message)
    )
}

fn escape_data(text: &str) -> String {
    text.replace('%', "%25")
        .replace('\r', "%0D")
        .replace('\n', "%0A")
}

fn escape_property(text: &str) -> String {
    escape_data(text).replace(':', "%3A").replace(',', "%2C")
}

type Format = fn(&Repo) -> Result<Findings, String>;

fn format(repo: &Repo) -> Result<Findings, String> {
    let mut findings = Findings::default();
    let checks: [Format; 3] = [cpp::format, qml::format, rust::format];
    for check in checks {
        findings.merge(check(repo)?);
    }
    Ok(findings)
}

fn report(target: &str, findings: Findings) -> ExitCode {
    let passed = findings.passed();
    let github = std::env::var("GITHUB_ACTIONS").is_ok_and(|value| value == "true");
    if !findings.log.is_empty() {
        print!("{}", findings.log);
    }
    for problem in &findings.problems {
        if github {
            println!("{}", annotation(target, problem));
        } else {
            eprintln!("{}", gnu_line(problem));
        }
    }
    for fix in &findings.fixes {
        eprintln!("  fix: {fix}");
    }
    if passed {
        ExitCode::SUCCESS
    } else {
        ExitCode::FAILURE
    }
}

fn main() -> ExitCode {
    let arguments: Vec<String> = std::env::args().skip(1).collect();
    let repo = match Repo::new() {
        Ok(repo) => repo,
        Err(message) => return fail(&message),
    };
    let args: Vec<&str> = arguments.iter().map(String::as_str).collect();
    let result = match args.as_slice() {
        ["format"] => format(&repo),
        ["cpp"] => cpp::lint(&repo),
        ["qml"] => qml::lint(&repo),
        ["rust"] => rust::lint(&repo),
        ["scripts"] => scripts::check(&repo),
        ["shaders"] => shaders::check(&repo),
        ["workflows"] => workflows::check(&repo),
        ["test-qml"] => qml_tests::test(&repo),
        ["test-rust"] => rust::test(&repo, None),
        ["test-rust", filter] => rust::test(&repo, Some(filter)),
        ["build-plugin"] => build(artifacts::install_plugin(&repo, false)),
        ["build-plugin", "--release"] => build(artifacts::install_plugin(&repo, true)),
        ["build-qml-tree"] => build(artifacts::build_qml_tree(&repo)),
        ["build-shaders"] => build(artifacts::build_shaders(&repo)),
        _ => return fail("expected a shell check, test or build target"),
    };
    match result {
        Ok(findings) => report(args[0], findings),
        Err(message) => fail(&message),
    }
}

fn build(result: Result<String, String>) -> Result<Findings, String> {
    result.map(|log| Findings {
        log,
        ..Findings::default()
    })
}

fn fail(message: &str) -> ExitCode {
    eprintln!("lonerism-shell-ci: {message}");
    ExitCode::FAILURE
}

#[cfg(test)]
mod tests;
