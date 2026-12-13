mod areas;
mod artifacts;
mod changed;
mod checks {
    pub mod cpp;
    pub mod qml;
    pub mod rust;
    pub mod scripts;
    pub mod shaders;
    pub mod workflows;
}
mod programs;
mod repo;
mod staged;

use std::process::ExitCode;
use std::time::{Duration, Instant};

use argh::FromArgs;

use crate::areas::Area;
use crate::checks::{cpp, qml, rust, scripts, shaders, workflows};
use crate::repo::Repo;

#[derive(FromArgs)]
#[argh(
    description = "checks, tests and builds the repository; without a command, runs every check and test"
)]
struct Arguments {
    #[argh(switch, description = "keep running after a check fails")]
    keep_going: bool,

    #[argh(subcommand)]
    command: Option<Command>,
}

#[derive(FromArgs)]
#[argh(subcommand)]
enum Command {
    Check(CheckCommand),
    Test(TestCommand),
    Build(BuildCommand),
    Staged(StagedCommand),
    Changed(ChangedCommand),
}

#[derive(FromArgs)]
#[argh(subcommand, name = "check", description = "one check, or all of them")]
struct CheckCommand {
    #[argh(subcommand)]
    check: Option<CheckName>,
}

#[derive(FromArgs)]
#[argh(subcommand)]
enum CheckName {
    Format(FormatCheck),
    Scripts(ScriptsCheck),
    Workflows(WorkflowsCheck),
    Shaders(ShadersCheck),
    Rust(RustCheck),
    Cpp(CppCheck),
    Qml(QmlCheck),
}

#[derive(FromArgs)]
#[argh(
    subcommand,
    name = "format",
    description = "the formatting of C++, QML and Rust"
)]
struct FormatCheck {}

#[derive(FromArgs)]
#[argh(subcommand, name = "scripts", description = "bash -n and shellcheck")]
struct ScriptsCheck {}

#[derive(FromArgs)]
#[argh(
    subcommand,
    name = "workflows",
    description = "actionlint, and that a workflow runs every check"
)]
struct WorkflowsCheck {}

#[derive(FromArgs)]
#[argh(
    subcommand,
    name = "shaders",
    description = "that every .qsb matches its .frag"
)]
struct ShadersCheck {}

#[derive(FromArgs)]
#[argh(
    subcommand,
    name = "rust",
    description = "cargo clippy on the whole workspace"
)]
struct RustCheck {}

#[derive(FromArgs)]
#[argh(
    subcommand,
    name = "cpp",
    description = "clang-tidy, after building the plugin"
)]
struct CppCheck {}

#[derive(FromArgs)]
#[argh(
    subcommand,
    name = "qml",
    description = "qmllint, after building the plugin and the module tree"
)]
struct QmlCheck {}

#[derive(FromArgs)]
#[argh(
    subcommand,
    name = "test",
    description = "cargo test on the whole workspace"
)]
struct TestCommand {
    #[argh(positional, description = "run only the tests whose names contain it")]
    filter: Option<String>,
}

#[derive(FromArgs)]
#[argh(
    subcommand,
    name = "build",
    description = "builds a part of the shell for a run of it"
)]
struct BuildCommand {
    #[argh(subcommand)]
    part: BuildPart,
}

#[derive(FromArgs)]
#[argh(subcommand)]
enum BuildPart {
    Plugin(PluginBuild),
    QmlTree(QmlTreeBuild),
    Shaders(ShadersBuild),
}

#[derive(FromArgs)]
#[argh(subcommand, name = "plugin", description = "the plugin, into bin/qml")]
struct PluginBuild {
    #[argh(switch, description = "build it optimized")]
    release: bool,
}

#[derive(FromArgs)]
#[argh(
    subcommand,
    name = "qml-tree",
    description = "the QML module tree qmlls reads, into .cache/qml-vfs"
)]
struct QmlTreeBuild {}

#[derive(FromArgs)]
#[argh(
    subcommand,
    name = "shaders",
    description = "a .qsb beside every .frag"
)]
struct ShadersBuild {}

#[derive(FromArgs)]
#[argh(
    subcommand,
    name = "staged",
    description = "the checks for the paths the index changes"
)]
struct StagedCommand {}

#[derive(FromArgs)]
#[argh(
    subcommand,
    name = "changed",
    description = "the areas the commits after a revision change"
)]
struct ChangedCommand {
    #[argh(positional, description = "the revision HEAD is compared with")]
    base: String,
}

impl CheckName {
    fn check(&self) -> Check {
        match self {
            CheckName::Format(_) => Check::Format,
            CheckName::Scripts(_) => Check::Scripts,
            CheckName::Workflows(_) => Check::Workflows,
            CheckName::Shaders(_) => Check::Shaders,
            CheckName::Rust(_) => Check::Rust,
            CheckName::Cpp(_) => Check::Cpp,
            CheckName::Qml(_) => Check::Qml,
        }
    }
}

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Check {
    Format,
    Scripts,
    Workflows,
    Shaders,
    Rust,
    Cpp,
    Qml,
    Test,
}

impl Check {
    // Quick checks first.
    pub const ALL: [Check; 8] = [
        Check::Format,
        Check::Scripts,
        Check::Workflows,
        Check::Shaders,
        Check::Rust,
        Check::Cpp,
        Check::Qml,
        Check::Test,
    ];

    pub fn name(self) -> &'static str {
        match self {
            Check::Format => "format",
            Check::Scripts => "scripts",
            Check::Workflows => "workflows",
            Check::Shaders => "shaders",
            Check::Rust => "rust",
            Check::Cpp => "cpp",
            Check::Qml => "qml",
            Check::Test => "test",
        }
    }

    pub fn builds(self) -> bool {
        matches!(self, Check::Rust | Check::Cpp | Check::Qml | Check::Test)
    }

    pub fn area(self) -> Area {
        match self {
            Check::Format => Area::Format,
            Check::Scripts => Area::Scripts,
            Check::Workflows => Area::Workflows,
            Check::Shaders => Area::Shaders,
            Check::Rust => Area::Rust,
            Check::Cpp => Area::Cpp,
            Check::Qml => Area::Qml,
            Check::Test => Area::Rust,
        }
    }

    fn run(self, repo: &Repo, filter: Option<&str>) -> Result<Findings, String> {
        match self {
            Check::Format => {
                let mut findings = Findings::default();
                for format in FORMATS {
                    findings.merge(format(repo)?);
                }
                Ok(findings)
            }
            Check::Scripts => scripts::check(repo),
            Check::Workflows => workflows::check(repo),
            Check::Shaders => shaders::check(repo),
            Check::Rust => rust::lint(repo),
            Check::Cpp => cpp::lint(repo),
            Check::Qml => qml::lint(repo),
            Check::Test => rust::test(repo, filter),
        }
    }
}

type Format = fn(&Repo) -> Result<Findings, String>;

const FORMATS: [Format; 3] = [cpp::format, qml::format, rust::format];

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

struct Output {
    github: bool,
}

impl Output {
    fn check(&self, check: Check, result: &Result<Findings, String>, elapsed: Duration) -> bool {
        let passed = matches!(result, Ok(findings) if findings.passed());
        if self.github
            && let Ok(findings) = result
            && !findings.log.is_empty()
        {
            println!("::group::{}", check.name());
            println!("{}", findings.log.trim_end());
            println!("::endgroup::");
        }
        let status = if passed { "passed" } else { "failed" };
        println!(
            "{:<11}{:<8}{:.1}s",
            check.name(),
            status,
            elapsed.as_secs_f64()
        );
        match result {
            Err(message) => self.problem(check, &Problem::general(message, "cargo ci")),
            Ok(findings) => {
                for problem in &findings.problems {
                    self.problem(check, problem);
                }
                let unplaced = findings
                    .problems
                    .iter()
                    .all(|problem| problem.line.is_none());
                if !passed && !self.github && unplaced && !findings.log.is_empty() {
                    eprintln!("{}", findings.log.trim_end());
                }
                for fix in &findings.fixes {
                    eprintln!("  fix: {fix}");
                }
            }
        }
        passed
    }

    fn problem(&self, check: Check, problem: &Problem) {
        if self.github {
            println!("{}", annotation(check, problem));
        } else {
            eprintln!("{}", gnu_line(problem));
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
fn annotation(check: Check, problem: &Problem) -> String {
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
    properties.push(format!("title={}", escape_property(check.name())));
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

fn main() -> ExitCode {
    let arguments: Vec<String> = std::env::args().skip(1).collect();
    let arguments: Vec<&str> = arguments.iter().map(String::as_str).collect();
    let arguments = match Arguments::from_args(&["cargo ci"], &arguments) {
        Ok(arguments) => arguments,
        Err(exit) if exit.status.is_ok() => {
            print!("{}", exit.output);
            return ExitCode::SUCCESS;
        }
        Err(exit) => {
            eprintln!("cargo ci: {}, see cargo ci --help", exit.output.trim_end());
            return ExitCode::from(2);
        }
    };

    let repo = match Repo::new() {
        Ok(repo) => repo,
        Err(message) => return fail(&message),
    };
    let mut keep_going = arguments.keep_going;
    let mut filter = None;
    let checks = match arguments.command {
        None => Check::ALL.to_vec(),
        Some(Command::Check(CheckCommand { check: Some(name) })) => vec![name.check()],
        Some(Command::Check(CheckCommand { check: None })) => Check::ALL
            .into_iter()
            .filter(|&check| check != Check::Test)
            .collect(),
        Some(Command::Test(test)) => {
            filter = test.filter;
            vec![Check::Test]
        }
        Some(Command::Build(build)) => {
            let built = match build.part {
                BuildPart::Plugin(plugin) => artifacts::install_plugin(&repo, plugin.release),
                BuildPart::QmlTree(_) => artifacts::build_qml_tree(&repo),
                BuildPart::Shaders(_) => artifacts::build_shaders(&repo),
            };
            return match built {
                Ok(lines) => {
                    print!("{lines}");
                    ExitCode::SUCCESS
                }
                Err(message) => fail(&message),
            };
        }
        Some(Command::Staged(_)) => {
            keep_going = true;
            match staged::checks(&repo) {
                Ok(checks) => checks,
                Err(message) => return fail(&message),
            }
        }
        Some(Command::Changed(changed)) => {
            return match changed::areas(&repo, &changed.base) {
                Ok(lines) => {
                    print!("{lines}");
                    ExitCode::SUCCESS
                }
                Err(message) => fail(&message),
            };
        }
    };

    let output = Output {
        github: std::env::var("GITHUB_ACTIONS").is_ok_and(|value| value == "true"),
    };
    if run(&repo, &output, &checks, keep_going, filter.as_deref()) {
        ExitCode::SUCCESS
    } else {
        ExitCode::FAILURE
    }
}

fn fail(message: &str) -> ExitCode {
    eprintln!("cargo ci: {message}");
    ExitCode::FAILURE
}

fn run(
    repo: &Repo,
    output: &Output,
    checks: &[Check],
    keep_going: bool,
    filter: Option<&str>,
) -> bool {
    let started = Instant::now();
    let mut failed = Vec::new();
    for (index, &check) in checks.iter().enumerate() {
        let start = Instant::now();
        let result = check.run(repo, filter);
        if output.check(check, &result, start.elapsed()) {
            continue;
        }
        failed.push(check.name());
        let left = checks.len() - index - 1;
        if !keep_going && left > 0 {
            println!(
                "stopped after {}: {} not run, --keep-going runs them",
                check.name(),
                count(left, "check")
            );
            return false;
        }
    }
    if checks.len() > 1 {
        if failed.is_empty() {
            println!(
                "{} passed in {:.1}s",
                count(checks.len(), "check"),
                started.elapsed().as_secs_f64()
            );
        } else {
            println!(
                "{} of {} failed: {}",
                failed.len(),
                count(checks.len(), "check"),
                failed.join(", ")
            );
        }
    }
    failed.is_empty()
}

fn count(number: usize, noun: &str) -> String {
    if number == 1 {
        format!("1 {noun}")
    } else {
        format!("{number} {noun}s")
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn gnu_line_names_what_it_knows() {
        let mut problem = Problem::in_file("shell/a.qml", "not formatted", "qmlformat");
        assert_eq!(gnu_line(&problem), "shell/a.qml: not formatted [qmlformat]");
        problem.line = Some(5);
        problem.column = Some(1);
        assert_eq!(
            gnu_line(&problem),
            "shell/a.qml:5:1: not formatted [qmlformat]"
        );
        let general = Problem::general("the plugin does not build", "cargo build");
        assert_eq!(
            gnu_line(&general),
            "cargo ci: the plugin does not build [cargo build]"
        );
    }

    #[test]
    fn annotation_escapes_properties_and_data() {
        let mut problem = Problem::in_file("a,b:c.qml", "50%\ndone", "qmllint");
        problem.line = Some(3);
        assert_eq!(
            annotation(Check::Qml, &problem),
            "::error file=a%2Cb%3Ac.qml,line=3,title=qml::50%25%0Adone [qmllint]"
        );
    }
}
