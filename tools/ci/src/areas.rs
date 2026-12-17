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
    Test,
}

impl Area {
    pub const ALL: [Area; 9] = [
        Area::Build,
        Area::Shaders,
        Area::Format,
        Area::Scripts,
        Area::Workflows,
        Area::Cpp,
        Area::Qml,
        Area::Rust,
        Area::Test,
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
            Area::Test => "test",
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
            Area::Test => {
                has_extension(path, &["rs"])
                    || (in_shell && has_extension(path, &["qml", "js"]))
                    || path.starts_with("shell/assets/")
                    || path.starts_with("shell/plugin/")
                    || path.starts_with("tests/auto/")
                    || path.starts_with("tests/shared/")
                    || path == "default/lonerism/config.toml"
                    || cargo
                    || path == ".github/workflows/test.yml"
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
mod tests;
