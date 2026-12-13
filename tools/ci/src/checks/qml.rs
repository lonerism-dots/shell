use std::fs;
use std::path::Path;

use crate::artifacts::{self, Build};
use crate::programs;
use crate::repo::{self, Repo, TempDir};
use crate::{Findings, Problem};

// qmlformat has no mode that only checks.
pub fn format(repo: &Repo) -> Result<Findings, String> {
    let files = repo.files(&["*.qml"])?;
    if files.is_empty() {
        return Ok(Findings::default());
    }
    let qmlformat = programs::qt6("qmlformat")?;
    let mut findings = Findings::default();
    let mut unformatted = Vec::new();
    for file in &files {
        let run = programs::run(repo.command(&qmlformat).arg(file))?;
        findings.log.push_str(&run.stderr);
        if !run.success {
            findings.failed = true;
            findings
                .problems
                .push(Problem::in_file(file, "cannot be formatted", "qmlformat"));
            continue;
        }
        let text = fs::read_to_string(repo.path(file))
            .map_err(|error| format!("cannot read {file}: {error}"))?;
        if run.stdout != text {
            findings
                .problems
                .push(Problem::in_file(file, "not formatted", "qmlformat"));
            unformatted.push(file.as_str());
        }
    }
    if !unformatted.is_empty() {
        let fix = format!("{} -i {}", qmlformat.display(), unformatted.join(" "));
        findings.fixes.push(fix);
    }
    Ok(findings)
}

pub fn lint(repo: &Repo) -> Result<Findings, String> {
    let qmllint = programs::qt6("qmllint")?;
    let plugin = match artifacts::build_plugin(repo, false, false)? {
        Build::Built(plugin) => plugin,
        Build::Failed(findings) => return Ok(findings),
    };
    let scratch = TempDir::new(repo)?;
    let imports = scratch.path().join("imports");
    artifacts::place_plugin(&plugin, &imports)?;
    artifacts::place_qml_tree(repo, &imports)?;
    place_stand_ins(&imports)?;

    let report = scratch.path().join("lint.json");
    // Absolute paths: with relative ones qmllint takes no singleton from the
    // qmldir. JSON: the text output leaves out warnings it counts.
    let run = programs::run(
        repo.command(&qmllint)
            .arg("-I")
            .arg(&imports)
            .args(["--max-warnings", "0", "--json"])
            .arg(&report)
            .args(repo::files_under(&imports.join("qs"), "qml")),
    )?;
    let problems = match fs::read_to_string(&report) {
        Ok(json) => problems_in(&json, &imports.join("qs"))?,
        Err(_) => Vec::new(),
    };
    Ok(Findings::of(&run, problems))
}

// #Hack qmllint 6.12 does not import a module without types of its own, such
// as Quickshell.Hyprland, and so misses the modules its qmldir imports. Each
// such module of Quickshell gets a stand-in that holds their types; goes once
// qmllint imports it.
fn place_stand_ins(imports: &Path) -> Result<(), String> {
    let root = programs::qml_import_directory("Quickshell")?;
    let qmldirs = repo::files_matching(&root.join("Quickshell"), |path| {
        path.file_name().is_some_and(|name| name == "qmldir")
    });
    for qmldir in qmldirs {
        let directory = qmldir.parent().unwrap_or(&root);
        let text = read(&qmldir)?;
        let imported: Vec<&str> = text
            .lines()
            .filter_map(|line| line.strip_prefix("import ")?.split_whitespace().next())
            .collect();
        let own_types = match directive(&text, "typeinfo") {
            Some(types) => read(&directory.join(types))?.contains("Component {"),
            None => false,
        };
        let (Some(module), false, false) =
            (directive(&text, "module"), own_types, imported.is_empty())
        else {
            continue;
        };
        let target = imports.join(directory.strip_prefix(&root).unwrap_or(directory));
        let mut stand_in = format!("module {module}\n");
        for name in imported {
            let source = root.join(name.replace('.', "/"));
            let source_text = read(&source.join("qmldir"))?;
            if let Some(types) = directive(&source_text, "typeinfo") {
                artifacts::copy_into(&source.join(types), &target)?;
                stand_in.push_str(&format!("typeinfo {types}\n"));
            }
            for line in source_text
                .lines()
                .filter(|line| line.starts_with("depends "))
            {
                if !stand_in.lines().any(|known| known == line) {
                    stand_in.push_str(line);
                    stand_in.push('\n');
                }
            }
        }
        fs::write(target.join("qmldir"), stand_in)
            .map_err(|error| format!("cannot write {}: {error}", target.display()))?;
    }
    Ok(())
}

fn directive<'a>(qmldir: &'a str, name: &str) -> Option<&'a str> {
    qmldir
        .lines()
        .find_map(|line| line.strip_prefix(name)?.strip_prefix(' '))
        .map(str::trim)
}

fn read(path: &Path) -> Result<String, String> {
    fs::read_to_string(path).map_err(|error| format!("cannot read {}: {error}", path.display()))
}

fn problems_in(json: &str, qs: &Path) -> Result<Vec<Problem>, String> {
    let report: serde_json::Value =
        serde_json::from_str(json).map_err(|error| format!("qmllint wrote no JSON: {error}"))?;
    let mut problems = Vec::new();
    for file in report["files"].as_array().into_iter().flatten() {
        let name = file["filename"].as_str().unwrap_or_default();
        let path = match Path::new(name).strip_prefix(qs) {
            Ok(relative) => format!("shell/{}", relative.display()),
            Err(_) => name.to_string(),
        };
        for warning in file["warnings"].as_array().into_iter().flatten() {
            // qmllint does not fail on these.
            if warning["type"] == "info" {
                continue;
            }
            problems.push(Problem {
                path: Some(path.clone()),
                line: warning["line"].as_u64(),
                column: warning["column"].as_u64(),
                message: warning["message"].as_str().unwrap_or_default().to_string(),
                source: format!("qmllint {}", warning["id"].as_str().unwrap_or_default()),
            });
        }
    }
    Ok(problems)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn maps_the_module_tree_back_to_shell() {
        let json = r#"{"files": [{"filename": "/tree/qs/services/Compositor.qml",
            "warnings": [{"line": 5, "column": 1, "message": "Failed to import", "id": "import", "type": "warning"},
                {"line": 6, "column": 1, "message": "Unused import", "id": "unused-imports", "type": "info"}]}]}"#;
        let problems = problems_in(json, Path::new("/tree/qs")).unwrap();
        assert_eq!(problems.len(), 1);
        assert_eq!(
            problems[0].path.as_deref(),
            Some("shell/services/Compositor.qml")
        );
        assert_eq!(problems[0].line, Some(5));
        assert_eq!(problems[0].column, Some(1));
        assert_eq!(problems[0].source, "qmllint import");
    }
}
