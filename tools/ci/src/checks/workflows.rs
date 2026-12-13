use std::fs;

use crate::areas::Area;
use crate::programs;
use crate::repo::{self, Repo};
use crate::{Check, Findings, Problem};

pub fn check(repo: &Repo) -> Result<Findings, String> {
    programs::require("actionlint", "actionlint")?;
    // #Hack actionlint 1.7.12 rejects the self-repository syntax `$/` that
    // GitHub accepts; goes once actionlint accepts it.
    let ignore = r#"specifying action "\$/"#;
    let run = programs::run(
        repo.command("actionlint")
            .args(["-oneline", "-ignore", ignore]),
    )?;
    let problems = programs::gnu_problems(repo, &run.stdout, "actionlint", &[]);
    let mut findings = Findings::of(&run, problems);
    findings.problems.extend(unused(repo)?);
    Ok(findings)
}

fn unused(repo: &Repo) -> Result<Vec<Problem>, String> {
    let mut workflows = String::new();
    for file in repo::files_under(&repo.path(".github/workflows"), "yml") {
        let text = fs::read_to_string(&file)
            .map_err(|error| format!("cannot read {}: {error}", file.display()))?;
        workflows.push_str(&without_comments(&text));
    }
    let commands = Check::ALL
        .into_iter()
        .map(|check| match check {
            Check::Test => "cargo ci test".to_string(),
            check => format!("cargo ci check {}", check.name()),
        })
        .chain(["cargo ci changed".to_string()]);
    let uncalled = commands
        .filter(|command| !mentions(&workflows, command))
        .map(|command| format!("no workflow runs {command}"));
    let unread = Area::ALL
        .into_iter()
        .map(Area::name)
        .filter(|area| !mentions(&workflows, &format!("steps.areas.outputs.{area}")))
        .map(|area| format!("no workflow reads the area {area} of cargo ci changed"));
    Ok(uncalled
        .chain(unread)
        .map(|message| Problem::in_file(".github/workflows", &message, "cargo ci"))
        .collect())
}

// Only as a whole word: `cargo ci qml` is not in `cargo ci qmlx`.
fn mentions(workflows: &str, words: &str) -> bool {
    workflows.match_indices(words).any(|(start, _)| {
        workflows[start + words.len()..]
            .chars()
            .next()
            .is_none_or(|next| !next.is_alphanumeric() && next != '-' && next != '_')
    })
}

fn without_comments(yaml: &str) -> String {
    yaml.lines()
        .filter(|line| !line.trim_start().starts_with('#'))
        .map(|line| format!("{line}\n"))
        .collect()
}

#[cfg(test)]
mod tests;
