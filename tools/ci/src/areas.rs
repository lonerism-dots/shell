#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Area {
    Build,
    Shaders,
    Format,
    Scripts,
    Workflows,
    Cpp,
    Qml,
    Rust,
}

impl Area {
    pub const ALL: [Area; 8] = [
        Area::Build,
        Area::Shaders,
        Area::Format,
        Area::Scripts,
        Area::Workflows,
        Area::Cpp,
        Area::Qml,
        Area::Rust,
    ];

    pub fn name(self) -> &'static str {
        match self {
            Area::Build => "build",
            Area::Shaders => "shaders",
            Area::Format => "format",
            Area::Scripts => "scripts",
            Area::Workflows => "workflows",
            Area::Cpp => "cpp",
            Area::Qml => "qml",
            Area::Rust => "rust",
        }
    }

    pub fn covers(self, path: &str) -> bool {
        let cargo =
            file_name(path) == "Cargo.toml" || path == "Cargo.lock" || path.starts_with(".cargo/");
        let in_shell = path.starts_with("shell/");
        match self {
            Area::Build => !unread_by_builds(path) || path == ".github/workflows/build.yml",
            Area::Shaders => {
                (in_shell && has_extension(path, &["frag", "qsb"]))
                    || path == ".github/workflows/build.yml"
            }
            Area::Format => {
                has_extension(path, &["cpp", "h", "qml", "rs"])
                    || file_name(path) == "Cargo.toml"
                    || path == "shell/plugin/.clang-format"
                    || path == ".qmlformat.ini"
                    || path == ".github/workflows/check-format.yml"
            }
            Area::Scripts => has_extension(path, &["sh"]) || path == ".github/workflows/lint.yml",
            Area::Workflows => {
                path.starts_with(".github/workflows/") || path.starts_with(".github/actions/")
            }
            Area::Cpp => {
                has_extension(path, &["cpp", "h"])
                    || path.starts_with("shell/plugin/")
                    || cargo
                    || path == ".github/workflows/lint.yml"
            }
            Area::Qml => {
                (in_shell && has_extension(path, &["qml", "js"]))
                    || path.starts_with("shell/plugin/")
                    || cargo
                    || path == ".github/workflows/lint.yml"
            }
            Area::Rust => {
                has_extension(path, &["rs"]) || cargo || path == ".github/workflows/lint.yml"
            }
        }
    }
}

pub fn touched(area: Area, paths: &[String]) -> bool {
    paths
        .iter()
        .any(|path| reaches_every_area(path) || area.covers(path))
}

fn reaches_every_area(path: &str) -> bool {
    path.starts_with("tools/ci/")
        || path == ".github/workflows/changes.yml"
        || path.starts_with(".github/actions/")
}

fn unread_by_builds(path: &str) -> bool {
    const FILES: [&str; 6] = [
        "shell/plugin/.clangd",
        "shell/plugin/.clang-format",
        ".qmlformat.ini",
        ".editorconfig",
        ".gitattributes",
        ".gitignore",
    ];
    const DIRECTORIES: [&str; 4] = ["docs/", ".github/", "tools/git-hooks/", ".vscode/"];
    has_extension(path, &["md"])
        || FILES.contains(&path)
        || DIRECTORIES
            .iter()
            .any(|directory| path.starts_with(directory))
}

fn file_name(path: &str) -> &str {
    path.rsplit('/').next().unwrap_or(path)
}

fn has_extension(path: &str, extensions: &[&str]) -> bool {
    file_name(path)
        .rsplit_once('.')
        .is_some_and(|(_, extension)| extensions.contains(&extension))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn areas_of(path: &str) -> Vec<&'static str> {
        let paths = [path.to_string()];
        Area::ALL
            .into_iter()
            .filter(|&area| touched(area, &paths))
            .map(Area::name)
            .collect()
    }

    #[test]
    fn a_qml_file_needs_the_build_its_format_and_qmllint() {
        assert_eq!(
            areas_of("shell/modules/bar/Bar.qml"),
            ["build", "format", "qml"]
        );
    }

    #[test]
    fn documentation_needs_nothing() {
        assert!(areas_of("docs/contributing/checks.md").is_empty());
        assert!(areas_of("README.md").is_empty());
    }

    #[test]
    fn the_lock_file_needs_every_rust_build() {
        assert_eq!(areas_of("Cargo.lock"), ["build", "cpp", "qml", "rust"]);
    }

    #[test]
    fn a_workflow_needs_its_own_jobs() {
        assert_eq!(
            areas_of(".github/workflows/build.yml"),
            ["build", "shaders", "workflows"]
        );
        assert_eq!(areas_of(".github/workflows/test.yml"), ["workflows"]);
    }

    #[test]
    fn tools_ci_needs_every_area() {
        assert_eq!(areas_of("tools/ci/src/main.rs").len(), Area::ALL.len());
        assert_eq!(areas_of("tools/ci/Dockerfile").len(), Area::ALL.len());
    }

    #[test]
    fn the_rust_side_of_the_bridge_needs_clang_tidy() {
        assert!(areas_of("shell/plugin/src/bridge.rs").contains(&"cpp"));
    }

    #[test]
    fn a_manifest_needs_the_format() {
        assert!(areas_of("Cargo.toml").contains(&"format"));
        assert!(areas_of("shell/plugin/Cargo.toml").contains(&"format"));
    }

    #[test]
    fn a_shader_needs_its_check_and_the_build() {
        assert_eq!(
            areas_of("shell/assets/shaders/box.frag"),
            ["build", "shaders"]
        );
    }

    #[test]
    fn a_developer_script_needs_only_its_lint_and_the_build() {
        assert_eq!(areas_of("tools/build-shaders.sh"), ["build", "scripts"]);
    }
}
