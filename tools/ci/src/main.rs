mod areas;
mod artifacts;
mod changed;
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
use std::time::{Duration, Instant};

use crate::checks::{cpp, qml, qml_tests, rust, scripts, shaders, workflows};
use crate::repo::Repo;

#[derive(Clone, Copy, PartialEq, Eq)]
struct Flag {
    short: Option<char>,
    long: &'static str,
}

impl Flag {
    const fn new(short: char, long: &'static str) -> Self {
        Self {
            short: Some(short),
            long,
        }
    }

    fn matches(self, argument: &str) -> bool {
        argument == self.long
            || self.short.is_some_and(|short| {
                argument.len() == 2 && argument.starts_with('-') && argument.ends_with(short)
            })
    }

    fn notation(self) -> String {
        match self.short {
            Some(short) => format!("{{-{short} {}}}", self.long),
            None => self.long.to_string(),
        }
    }

    fn option(self, description: &str) -> String {
        let name = match self.short {
            Some(short) => format!("-{short}, {}", self.long),
            None => self.long.to_string(),
        };
        format!("    {name:<16}  {description}\n")
    }
}

const HELP: Flag = Flag::new('h', "--help");
const KEEP_GOING: Flag = Flag::new('k', "--keep-going");
const RELEASE: Flag = Flag {
    short: None,
    long: "--release",
};

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Operation {
    Check,
    Test,
    Build,
    Changed,
}

impl Operation {
    const ALL: [Self; 4] = [Self::Check, Self::Test, Self::Build, Self::Changed];

    const fn flag(self) -> Flag {
        match self {
            Self::Check => Flag::new('C', "--check"),
            Self::Test => Flag::new('T', "--test"),
            Self::Build => Flag::new('B', "--build"),
            Self::Changed => Flag::new('D', "--changed"),
        }
    }

    const fn syntax(self) -> &'static str {
        match self {
            Self::Check => "[options] [checks...]",
            Self::Test => "[suites...] [-- <filter>]",
            Self::Build => "[options] <target> [...]",
            Self::Changed => "<revision>",
        }
    }

    fn options(operation: Option<Self>) -> &'static [(Flag, &'static str)] {
        const HELP_OPTION: (Flag, &str) = (HELP, "display this help");
        const KEEP_GOING_OPTION: (Flag, &str) =
            (KEEP_GOING, "continue after a check or build fails");
        const RELEASE_OPTION: (Flag, &str) = (RELEASE, "build the plugin with optimizations");
        match operation {
            Some(Self::Build) => &[RELEASE_OPTION, KEEP_GOING_OPTION, HELP_OPTION],
            None | Some(Self::Check) => &[KEEP_GOING_OPTION, HELP_OPTION],
            Some(Self::Test | Self::Changed) => &[HELP_OPTION],
        }
    }

    fn help(operation: Option<Self>) -> String {
        use std::fmt::Write as _;

        let mut help = String::new();
        if let Some(operation) = operation {
            let _ = writeln!(
                help,
                "usage:  cargo ci {} {}",
                operation.flag().notation(),
                operation.syntax()
            );
            match operation {
                Self::Check => {
                    let _ = writeln!(
                        help,
                        "checks: {}",
                        target_names(Check::selectable(), Check::name)
                    );
                }
                Self::Test => {
                    let _ = writeln!(
                        help,
                        "suites: {}",
                        target_names(TestSuite::ALL, TestSuite::name)
                    );
                    help.push_str(
                        "filter: match Rust test names. Select rust or omit the suite.\n",
                    );
                }
                Self::Build => {
                    let _ = writeln!(
                        help,
                        "targets: {}",
                        target_names(BuildTarget::ALL, BuildTarget::name)
                    );
                }
                Self::Changed => help.push_str("revision: the revision HEAD is compared with\n"),
            }
            help.push_str("options:\n");
            for &(flag, description) in Self::options(Some(operation)) {
                help.push_str(&flag.option(description));
            }
        } else {
            help.push_str("usage:  cargo ci [operation] [...]\noperations:\n");
            let _ = writeln!(help, "    cargo ci {}", HELP.notation());
            for operation in Self::ALL {
                let _ = writeln!(
                    help,
                    "    cargo ci {:<15} {}",
                    operation.flag().notation(),
                    operation.syntax()
                );
            }
            let _ = writeln!(
                help,
                "\nwith no operation, run all checks and tests\nuse 'cargo ci {}' with an operation for its targets and options",
                HELP.notation()
            );
        }
        help
    }
}

fn target_names<T>(
    targets: impl IntoIterator<Item = T>,
    name: impl Fn(T) -> &'static str,
) -> String {
    targets.into_iter().map(name).collect::<Vec<_>>().join(", ")
}

fn select_targets<T: Copy>(
    names: &[&str],
    targets: impl Iterator<Item = T> + Clone,
    name: impl Fn(T) -> &'static str,
    kind: &str,
) -> Result<Vec<T>, String> {
    if names.is_empty() {
        return Ok(targets.collect());
    }
    names
        .iter()
        .map(|&requested| {
            targets
                .clone()
                .find(|&target| name(target) == requested)
                .ok_or_else(|| format!("unknown {kind} {requested:?}"))
        })
        .collect()
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum TestSuite {
    Rust,
    Qml,
}

impl TestSuite {
    const ALL: [Self; 2] = [Self::Rust, Self::Qml];

    fn name(self) -> &'static str {
        match self {
            Self::Rust => "rust",
            Self::Qml => "qml",
        }
    }
}

struct TestPlan<'a> {
    suites: Vec<TestSuite>,
    rust_filter: Option<&'a str>,
}

impl TestPlan<'_> {
    fn all() -> Self {
        Self {
            suites: TestSuite::ALL.to_vec(),
            rust_filter: None,
        }
    }

    fn label(&self) -> String {
        match self.suites.as_slice() {
            [suite] => format!("{} tests", suite.name()),
            suites => suites
                .iter()
                .map(|suite| suite.name())
                .collect::<Vec<_>>()
                .join(", "),
        }
    }

    fn run(&self, repo: &Repo) -> Findings {
        let mut findings = Findings::default();
        for suite in &self.suites {
            let result = match suite {
                TestSuite::Rust => rust::test(repo, self.rust_filter),
                TestSuite::Qml => qml_tests::test(repo),
            };
            match result {
                Ok(suite) => findings.merge(suite),
                Err(error) => findings
                    .problems
                    .push(Problem::general(&error, suite.name())),
            }
        }
        findings
    }
}

struct BuildArgs {
    release: bool,
    targets: Vec<BuildTarget>,
}

#[derive(Clone, Copy, PartialEq, Eq)]
enum BuildTarget {
    Plugin,
    QmlTree,
    Shaders,
}

impl BuildTarget {
    const ALL: [Self; 3] = [Self::Plugin, Self::QmlTree, Self::Shaders];

    fn name(self) -> &'static str {
        match self {
            Self::Plugin => "plugin",
            Self::QmlTree => "qml-tree",
            Self::Shaders => "shaders",
        }
    }
}

enum Invocation<'a> {
    Run {
        command: Command<'a>,
        keep_going: bool,
    },
    Help(Option<Operation>),
}

enum Command<'a> {
    All,
    Check(Vec<Check>),
    Test(TestPlan<'a>),
    Build(BuildArgs),
    Changed(&'a str),
}

impl<'a> Invocation<'a> {
    fn parse(arguments: &'a [String]) -> Result<Self, String> {
        let mut sections = arguments.splitn(2, |argument| argument == "--");
        let before = sections.next().unwrap_or_default();
        let after = sections.next().unwrap_or_default();
        let mut targets = Vec::new();
        let mut flags = Vec::new();
        for argument in before {
            if let Some(short) = argument.strip_prefix('-')
                && !short.is_empty()
                && short.bytes().all(|byte| byte.is_ascii_alphabetic())
            {
                flags.extend(short.chars().map(|flag| format!("-{flag}")));
            } else if argument.starts_with('-') && argument != "-" {
                flags.push(argument.clone());
            } else {
                targets.push(argument.as_str());
            }
        }

        let mut operation = None;
        let mut options = Vec::new();
        for flag in &flags {
            if let Some(selected) = Operation::ALL
                .into_iter()
                .find(|mode| mode.flag().matches(flag))
            {
                if operation.replace(selected).is_some() {
                    return Err("select only one operation".to_string());
                }
            } else {
                options.push(flag);
            }
        }
        let options: Vec<Flag> = options
            .into_iter()
            .map(|option| {
                Operation::options(operation)
                    .iter()
                    .find(|(flag, _)| flag.matches(option))
                    .map(|&(flag, _)| flag)
                    .ok_or_else(|| format!("unknown option {option:?} for this operation"))
            })
            .collect::<Result<_, _>>()?;
        if options.contains(&HELP) {
            return Ok(Self::Help(operation));
        }
        if operation != Some(Operation::Test) {
            targets.extend(after.iter().map(String::as_str));
        }

        let command = match operation {
            None if targets.is_empty() => Command::All,
            None => {
                return Err(format!(
                    "select an operation before giving targets: {}",
                    targets.join(" ")
                ));
            }
            Some(Operation::Check) => Command::Check(select_targets(
                &targets,
                Check::selectable(),
                Check::name,
                "check",
            )?),
            Some(Operation::Test) => {
                let rust_filter = match after {
                    [] => None,
                    [filter] => Some(filter.as_str()),
                    _ => return Err("expected one Rust test-name filter after --".to_string()),
                };
                let suites = if targets.is_empty() && rust_filter.is_some() {
                    vec![TestSuite::Rust]
                } else {
                    select_targets(
                        &targets,
                        TestSuite::ALL.into_iter(),
                        TestSuite::name,
                        "test suite",
                    )?
                };
                if rust_filter.is_some() && suites != [TestSuite::Rust] {
                    return Err("the test-name filter requires the Rust suite alone".to_string());
                }
                Command::Test(TestPlan {
                    suites,
                    rust_filter,
                })
            }
            Some(Operation::Build) => {
                let release = options.contains(&RELEASE);
                if targets.is_empty() {
                    return Err("name at least one build target".to_string());
                }
                let targets = select_targets(
                    &targets,
                    BuildTarget::ALL.into_iter(),
                    BuildTarget::name,
                    "build target",
                )?;
                if release && !targets.contains(&BuildTarget::Plugin) {
                    return Err(format!("{} requires the plugin target", RELEASE.long));
                }
                Command::Build(BuildArgs { release, targets })
            }
            Some(Operation::Changed) => {
                let [base] = targets.as_slice() else {
                    return Err("give exactly one revision".to_string());
                };
                Command::Changed(base)
            }
        };
        Ok(Self::Run {
            command,
            keep_going: options.contains(&KEEP_GOING),
        })
    }
}

impl Command<'_> {
    fn run(self, repo: &Repo, keep_going: bool) -> ExitCode {
        let (checks, tests) = match self {
            Command::All => (Check::ALL.to_vec(), TestPlan::all()),
            Command::Check(checks) => (checks, TestPlan::all()),
            Command::Test(tests) => (vec![Check::Test], tests),
            Command::Build(build) => {
                let mut status = ExitCode::SUCCESS;
                for target in build.targets {
                    let result = match target {
                        BuildTarget::Plugin => artifacts::install_plugin(repo, build.release),
                        BuildTarget::QmlTree => artifacts::build_qml_tree(repo),
                        BuildTarget::Shaders => artifacts::build_shaders(repo),
                    };
                    match result {
                        Ok(lines) => print!("{lines}"),
                        Err(message) => {
                            status = fail(&message);
                            if !keep_going {
                                break;
                            }
                        }
                    }
                }
                return status;
            }
            Command::Changed(base) => {
                return match changed::areas(repo, base) {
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
        if run(repo, &output, &checks, keep_going, &tests) {
            ExitCode::SUCCESS
        } else {
            ExitCode::FAILURE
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

    fn selectable() -> impl Iterator<Item = Self> + Clone {
        Self::ALL.into_iter().filter(|&check| check != Self::Test)
    }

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

    fn run(self, repo: &Repo, tests: &TestPlan<'_>) -> Result<Findings, String> {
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
            Check::Test => Ok(tests.run(repo)),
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
    fn check(
        &self,
        check: Check,
        tests: &TestPlan<'_>,
        result: &Result<Findings, String>,
        elapsed: Duration,
    ) -> bool {
        let passed = matches!(result, Ok(findings) if findings.passed());
        if self.github
            && let Ok(findings) = result
            && !findings.log.is_empty()
        {
            println!("::group::{}", check.name());
            println!("{}", findings.log.trim_end());
            println!("::endgroup::");
        }
        let test_label;
        let name = if check == Check::Test {
            test_label = tests.label();
            &test_label
        } else {
            check.name()
        };
        let status = if passed { "passed" } else { "failed" };
        println!("{name:<10} {status:<8}{:.1}s", elapsed.as_secs_f64());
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
    let (command, keep_going) = match Invocation::parse(&arguments) {
        Ok(Invocation::Help(operation)) => {
            print!("{}", Operation::help(operation));
            return ExitCode::SUCCESS;
        }
        Ok(Invocation::Run {
            command,
            keep_going,
        }) => (command, keep_going),
        Err(message) => {
            eprintln!("cargo ci: {message}, see cargo ci {}", HELP.long);
            return ExitCode::from(2);
        }
    };
    match Repo::new() {
        Ok(repo) => command.run(&repo, keep_going),
        Err(message) => fail(&message),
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
    tests: &TestPlan<'_>,
) -> bool {
    let started = Instant::now();
    let mut failed = Vec::new();
    for (index, &check) in checks.iter().enumerate() {
        let start = Instant::now();
        let result = check.run(repo, tests);
        if output.check(check, tests, &result, start.elapsed()) {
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
mod tests;
