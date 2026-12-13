use crate::Findings;
use crate::artifacts::{self, Build};
use crate::programs;
use crate::repo::Repo;

pub fn format(repo: &Repo) -> Result<Findings, String> {
    let files = repo.files(&["*.cpp", "*.h"])?;
    if files.is_empty() {
        return Ok(Findings::default());
    }
    programs::require("clang-format", "clang")?;
    let run = programs::run(
        repo.command("clang-format")
            .args(["--dry-run", "--Werror"])
            .args(&files),
    )?;
    let problems = programs::gnu_problems(repo, &run.stderr, "clang-format", &["error"]);
    let mut findings = Findings::of(&run, problems);
    let mut unformatted: Vec<&str> = findings
        .problems
        .iter()
        .filter_map(|problem| problem.path.as_deref())
        .collect();
    unformatted.dedup();
    if !unformatted.is_empty() {
        let fix = format!("clang-format -i {}", unformatted.join(" "));
        findings.fixes.push(fix);
    }
    Ok(findings)
}

pub fn lint(repo: &Repo) -> Result<Findings, String> {
    programs::require("run-clang-tidy", "clang")?;
    let plugin = match artifacts::build_plugin(repo, false, false)? {
        Build::Built(plugin) => plugin,
        Build::Failed(findings) => return Ok(findings),
    };
    let jobs = std::thread::available_parallelism().map_or(1, |jobs| jobs.get());
    let root = repo.root().display();
    let run = programs::run(
        repo.command("run-clang-tidy")
            .arg("-p")
            .arg(&plugin.out_dir)
            .arg(format!(
                "-config-file={}",
                repo.path("shell/plugin/.clang-tidy").display()
            ))
            .args(["-quiet", "-j", &jobs.to_string()])
            // build.rs passes -mno-direct-extern-access to GCC, and clang
            // rejects it.
            .arg("-removed-arg=-mno-direct-extern-access")
            .arg(format!("-source-filter={root}/shell/plugin/.*\\.cpp$")),
    )?;
    let problems = programs::gnu_problems(repo, &run.log(), "clang-tidy", &["error", "warning"]);
    Ok(Findings::of(&run, problems))
}
