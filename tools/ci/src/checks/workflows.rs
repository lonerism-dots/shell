use std::fs;

use crate::areas::Area;
use crate::programs;
use crate::repo::{self, Repo};
use crate::{Check, Command, Findings, Invocation, Operation, Problem, TestSuite};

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
    let (checks, suites, changed) = coverage(&workflows);
    let uncalled = Check::ALL
        .into_iter()
        .filter_map(|check| match check {
            Check::Test if !TestSuite::ALL.iter().all(|suite| suites.contains(suite)) => {
                Some(format!("cargo ci {}", Operation::Test.flag().long))
            }
            Check::Test => None,
            check if !checks.contains(&check) => Some(format!(
                "cargo ci {} {}",
                Operation::Check.flag().long,
                check.name()
            )),
            _ => None,
        })
        .chain((!changed).then(|| format!("cargo ci {}", Operation::Changed.flag().long)))
        .map(|command| format!("no workflow runs {command}"));
    let unread = Area::ALL
        .into_iter()
        .map(Area::name)
        .filter(|area| !mentions(&workflows, &format!("steps.areas.outputs.{area}")))
        .map(|area| {
            format!(
                "no workflow reads the area {area} of cargo ci {}",
                Operation::Changed.flag().long
            )
        });
    Ok(uncalled
        .chain(unread)
        .map(|message| Problem::in_file(".github/workflows", &message, "cargo ci"))
        .collect())
}

fn coverage(workflows: &str) -> (Vec<Check>, Vec<TestSuite>, bool) {
    let mut checks = Vec::new();
    let mut suites = Vec::new();
    let mut changed = false;
    for line in workflows.lines().map(str::trim_start) {
        let line = line
            .strip_prefix("run:")
            .or_else(|| line.strip_prefix("- run:"))
            .unwrap_or(line);
        let mut words = line.split_whitespace();
        if words.next() != Some("cargo") || words.next() != Some("ci") {
            continue;
        }
        let arguments: Vec<_> = words
            .take_while(|word| !word.starts_with(['#', '>', '<', '|', '&', ';']))
            .map(str::to_string)
            .collect();
        let Ok(Invocation::Run { command, .. }) = Invocation::parse(&arguments) else {
            continue;
        };
        match command {
            Command::All => {
                checks.extend(Check::ALL);
                suites.extend(TestSuite::ALL);
            }
            Command::Check(selected) => checks.extend(selected),
            Command::Test(plan) if plan.rust_filter.is_none() => suites.extend(plan.suites),
            Command::Changed(_) => changed = true,
            _ => {}
        }
    }
    (checks, suites, changed)
}

// Only as a whole word so one area cannot stand in for another.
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
