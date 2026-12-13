use crate::programs;
use crate::repo::Repo;
use crate::{Findings, Problem};

pub fn check(repo: &Repo) -> Result<Findings, String> {
    let files = repo.files(&["*.sh"])?;
    if files.is_empty() {
        return Ok(Findings::default());
    }
    programs::require("shellcheck", "shellcheck")?;
    let mut findings = Findings::default();
    for file in &files {
        let run = programs::run(repo.command("bash").args(["-n", file]))?;
        if !run.success {
            let mut problems = syntax_errors(&run.stderr);
            if problems.is_empty() {
                problems.push(Problem::in_file(file, "does not parse", "bash -n"));
            }
            findings.merge(Findings::of(&run, problems));
        }
    }
    let run = programs::run(
        repo.command("shellcheck")
            .args(["--external-sources", "--format=gcc"])
            .args(&files),
    )?;
    let severities = ["error", "warning", "note"];
    let problems = programs::gnu_problems(repo, &run.stdout, "shellcheck", &severities);
    findings.merge(Findings::of(&run, problems));
    Ok(findings)
}

// bash -n follows a syntax error with the line it failed on, in backticks.
fn syntax_errors(stderr: &str) -> Vec<Problem> {
    stderr
        .lines()
        .filter_map(|line| {
            let (path, rest) = line.split_once(": line ")?;
            let (number, message) = rest.split_once(": ")?;
            if message.starts_with('`') {
                return None;
            }
            let mut problem = Problem::in_file(path, message, "bash -n");
            problem.line = Some(number.parse().ok()?);
            Some(problem)
        })
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn reads_a_syntax_error() {
        let problems = syntax_errors(
            "tools/run.sh: line 3: syntax error near unexpected token `fi'\n\
             tools/run.sh: line 3: `fi'\n",
        );
        assert_eq!(problems.len(), 1);
        assert_eq!(problems[0].path.as_deref(), Some("tools/run.sh"));
        assert_eq!(problems[0].line, Some(3));
        assert_eq!(
            problems[0].message,
            "syntax error near unexpected token `fi'"
        );
    }
}
