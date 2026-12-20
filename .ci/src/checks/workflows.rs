use crate::Findings;
use crate::programs;
use crate::repo::Repo;

pub fn check(repo: &Repo) -> Result<Findings, String> {
    programs::require("actionlint", "actionlint")?;
    let run = programs::run(repo.command("actionlint").arg("-oneline"))?;
    let problems = programs::gnu_problems(repo, &run.stdout, "actionlint", &[]);
    Ok(Findings::of(&run, problems))
}
