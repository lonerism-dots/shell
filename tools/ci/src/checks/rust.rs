use crate::programs;
use crate::repo::Repo;
use crate::{Findings, Problem};

pub fn format(repo: &Repo) -> Result<Findings, String> {
    let run = programs::run(programs::cargo(repo).args([
        "fmt",
        "--all",
        "--",
        "--check",
        "--files-with-diff",
    ]))?;
    let problems: Vec<Problem> = run
        .stdout
        .lines()
        .filter(|line| !line.is_empty())
        .map(|path| Problem::in_file(&repo.relative(path), "not formatted", "rustfmt"))
        .collect();
    let mut findings = Findings::of(&run, problems);
    findings.log = run.stderr;
    if !findings.problems.is_empty() {
        findings.fixes.push("cargo fmt --all".to_string());
    }
    Ok(findings)
}

pub fn test(repo: &Repo, filter: Option<&str>) -> Result<Findings, String> {
    let mut command = programs::cargo(repo);
    command.args(["test", "--workspace", "--locked", "--"]);
    command.args(filter);
    let run = programs::run(&mut command)?;
    let problems = run
        .stdout
        .lines()
        .filter_map(|line| line.strip_prefix("test ")?.strip_suffix(" ... FAILED"))
        .map(|name| Problem::general(&format!("{name} failed"), "cargo test"))
        .collect();
    Ok(Findings::of(&run, problems))
}

pub fn lint(repo: &Repo) -> Result<Findings, String> {
    let run = programs::run(programs::cargo(repo).args([
        "clippy",
        "--workspace",
        "--all-targets",
        "--locked",
        "--message-format=short",
        "--",
        "-D",
        "warnings",
    ]))?;
    let problems = programs::gnu_problems(repo, &run.stderr, "clippy", &["error", "warning"]);
    Ok(Findings::of(&run, problems))
}
