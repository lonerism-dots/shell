use std::fs;
use std::path::PathBuf;

use crate::artifacts;
use crate::programs;
use crate::repo::{self, Repo, TempDir};
use crate::{Findings, Problem};

pub fn check(repo: &Repo) -> Result<Findings, String> {
    let qsb = programs::qsb()?;
    let scratch = TempDir::new(repo)?;
    let built = scratch.path().join("built.qsb");
    let mut findings = Findings::default();
    for source in repo::files_under(&repo.path("qml"), "frag") {
        let name = repo.relative(&source.to_string_lossy());
        let run = artifacts::compile_shader(repo, &qsb, &source, &built)?;
        if !run.success {
            let problem = Problem::in_file(&name, "does not compile", "qsb");
            findings.merge(Findings::of(&run, vec![problem]));
            continue;
        }
        let committed = PathBuf::from(format!("{}.qsb", source.display()));
        let message = if !committed.is_file() {
            "has no .qsb"
        } else if fs::read(&built).ok() != fs::read(&committed).ok() {
            "does not match its .qsb"
        } else {
            continue;
        };
        findings
            .problems
            .push(Problem::in_file(&name, message, "qsb"));
    }
    if !findings.problems.is_empty() {
        findings
            .fixes
            .push("cargo ci -R shell/shaders-build (from ci/)".to_string());
    }
    for shader in repo::files_under(&repo.path("qml"), "qsb") {
        if !shader.with_extension("").is_file() {
            let name = repo.relative(&shader.to_string_lossy());
            findings
                .problems
                .push(Problem::in_file(&name, "has no source", "qsb"));
        }
    }
    Ok(findings)
}
