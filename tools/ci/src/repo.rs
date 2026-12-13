use std::ffi::OsStr;
use std::fs;
use std::io;
use std::os::unix::fs::DirBuilderExt;
use std::path::{Path, PathBuf};
use std::process::Command;

use crate::programs;

pub struct Repo {
    root: PathBuf,
}

impl Repo {
    // The tree around the current directory, not where tools/ci was built.
    pub fn new() -> Result<Repo, String> {
        let current = std::env::current_dir()
            .map_err(|error| format!("cannot read the current directory: {error}"))?;
        current
            .ancestors()
            .find(|directory| directory.join("tools/ci/Cargo.toml").is_file())
            .map(|root| Repo {
                root: root.to_path_buf(),
            })
            .ok_or_else(|| "not inside the repository".to_string())
    }

    pub fn root(&self) -> &Path {
        &self.root
    }

    pub fn path(&self, relative: impl AsRef<Path>) -> PathBuf {
        self.root.join(relative)
    }

    pub fn relative(&self, path: &str) -> String {
        match Path::new(path).strip_prefix(&self.root) {
            Ok(relative) => relative.to_string_lossy().into_owned(),
            Err(_) => path.to_string(),
        }
    }

    pub fn command(&self, program: impl AsRef<OsStr>) -> Command {
        let mut command = Command::new(program);
        command.current_dir(&self.root);
        command
    }

    pub fn files(&self, pathspecs: &[&str]) -> Result<Vec<String>, String> {
        let mut command = self.command("git");
        command
            .args([
                "ls-files",
                "-z",
                "--cached",
                "--others",
                "--exclude-standard",
                "--",
            ])
            .args(pathspecs);
        let mut files = self.paths(&mut command)?;
        files.retain(|file| self.path(file).is_file());
        files.sort();
        files.dedup();
        Ok(files)
    }

    pub fn changed(&self, arguments: &[&str]) -> Result<Vec<String>, String> {
        let mut command = self.command("git");
        command
            .args(["diff", "--name-only", "-z", "--no-renames"])
            .args(arguments);
        self.paths(&mut command)
    }

    fn paths(&self, command: &mut Command) -> Result<Vec<String>, String> {
        let run = programs::run(command)?;
        if !run.success {
            return Err(format!("git failed: {}", run.stderr.trim_end()));
        }
        Ok(run
            .stdout
            .split('\0')
            .filter(|path| !path.is_empty())
            .map(str::to_string)
            .collect())
    }
}

pub fn files_under(directory: &Path, extension: &str) -> Vec<PathBuf> {
    files_matching(directory, |path| {
        path.extension().is_some_and(|found| found == extension)
    })
}

pub fn files_matching(directory: &Path, matches: impl Fn(&Path) -> bool) -> Vec<PathBuf> {
    let mut files = Vec::new();
    let mut directories = vec![directory.to_path_buf()];
    while let Some(directory) = directories.pop() {
        let Ok(entries) = fs::read_dir(&directory) else {
            continue;
        };
        for entry in entries.flatten() {
            let path = entry.path();
            if path.is_dir() {
                directories.push(path);
            } else if matches(&path) {
                files.push(path);
            }
        }
    }
    files.sort();
    files
}

pub struct TempDir {
    path: PathBuf,
}

impl TempDir {
    // In .cache/ci, named by the process: a run stopped by a signal leaves its
    // directory there, and a later run removes it.
    pub fn new(repo: &Repo) -> Result<TempDir, String> {
        let base = repo.path(".cache/ci");
        fs::create_dir_all(&base)
            .map_err(|error| format!("cannot create {}: {error}", base.display()))?;
        remove_abandoned(&base);
        let process = std::process::id();
        for attempt in 0..100 {
            let path = base.join(format!("{process}-{attempt}"));
            match fs::DirBuilder::new().mode(0o700).create(&path) {
                Ok(()) => return Ok(TempDir { path }),
                Err(error) if error.kind() == io::ErrorKind::AlreadyExists => continue,
                Err(error) => return Err(format!("cannot create {}: {error}", path.display())),
            }
        }
        Err(format!("cannot create a directory in {}", base.display()))
    }

    pub fn path(&self) -> &Path {
        &self.path
    }
}

fn remove_abandoned(base: &Path) {
    let Ok(entries) = fs::read_dir(base) else {
        return;
    };
    for entry in entries.flatten() {
        let name = entry.file_name().to_string_lossy().into_owned();
        let Some(Ok(process)) = name.split('-').next().map(str::parse::<u32>) else {
            continue;
        };
        if !Path::new("/proc").join(process.to_string()).exists() {
            let _ = fs::remove_dir_all(entry.path());
        }
    }
}

impl Drop for TempDir {
    fn drop(&mut self) {
        let _ = fs::remove_dir_all(&self.path);
    }
}
