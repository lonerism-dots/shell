use std::fs::{File, Permissions};
use std::os::unix::fs::{PermissionsExt, symlink};

use tempfile::TempDir;

use super::*;

fn temporary() -> TempDir {
    tempfile::tempdir().expect("a temporary directory")
}

fn at(directory: &TempDir, name: &str) -> String {
    directory
        .path()
        .join(name)
        .to_str()
        .expect("a UTF-8 path")
        .to_string()
}

fn names_in(directory: &TempDir) -> Vec<String> {
    let mut names: Vec<String> = fs::read_dir(directory.path())
        .expect("a listing")
        .map(|entry| {
            entry
                .expect("an entry")
                .file_name()
                .into_string()
                .expect("a UTF-8 name")
        })
        .collect();
    names.sort();
    names
}

fn set_modified(path: &str, seconds: u64) {
    File::options()
        .write(true)
        .open(path)
        .and_then(|file| file.set_modified(SystemTime::UNIX_EPOCH + Duration::from_secs(seconds)))
        .expect("a new time");
}

#[test]
fn reads_a_file() {
    let directory = temporary();
    fs::write(at(&directory, "a"), "text").unwrap();
    let read = FileSystem::read(&at(&directory, "a"));
    assert!(read.ok);
    assert!(!read.missing);
    assert_eq!(read.text, "text");
}

#[test]
fn replaces_invalid_utf8() {
    let directory = temporary();
    fs::write(at(&directory, "a"), [b'a', 0xff]).unwrap();
    assert_eq!(FileSystem::read(&at(&directory, "a")).text, "a\u{fffd}");
}

#[test]
fn a_missing_file_is_missing() {
    let read = FileSystem::read(&at(&temporary(), "a"));
    assert!(!read.ok);
    assert!(read.missing);
    assert!(!read.reason.is_empty());
}

#[test]
fn a_broken_symlink_is_not_missing() {
    let directory = temporary();
    symlink(at(&directory, "nowhere"), at(&directory, "a")).unwrap();
    let read = FileSystem::read(&at(&directory, "a"));
    assert!(!read.ok);
    assert!(!read.missing);
}

#[test]
fn a_directory_is_not_read() {
    let directory = temporary();
    let read = FileSystem::read(&at(&directory, ""));
    assert!(!read.ok);
    assert!(!read.missing);
}

#[test]
fn writes_a_file_and_the_directories_it_needs() {
    let directory = temporary();
    let path = at(&directory, "a/b/config.toml");
    let written = FileSystem::write(&path, "text");
    assert!(written.ok, "{}", written.reason);
    assert_eq!(fs::read_to_string(path).unwrap(), "text");
}

#[test]
fn replaces_a_file_keeping_its_permissions_and_no_temporary_file() {
    let directory = temporary();
    let path = at(&directory, "config.toml");
    fs::write(&path, "old").unwrap();
    fs::set_permissions(&path, Permissions::from_mode(0o640)).unwrap();
    let written = FileSystem::write(&path, "new");
    assert!(written.ok, "{}", written.reason);
    assert_eq!(fs::read_to_string(&path).unwrap(), "new");
    let mode = fs::metadata(&path).unwrap().permissions().mode();
    assert_eq!(mode & 0o777, 0o640);
    assert_eq!(names_in(&directory), ["config.toml"]);
}

#[test]
fn does_not_write_over_a_directory_and_leaves_no_temporary_file() {
    let directory = temporary();
    fs::create_dir(at(&directory, "config.toml")).unwrap();
    let written = FileSystem::write(&at(&directory, "config.toml"), "text");
    assert!(!written.ok);
    assert!(!written.reason.is_empty());
    assert_eq!(names_in(&directory), ["config.toml"]);
}

#[test]
fn removes_a_file() {
    let directory = temporary();
    fs::write(at(&directory, "a"), "").unwrap();
    assert!(FileSystem::remove(&at(&directory, "a")));
    assert!(names_in(&directory).is_empty());
}

#[test]
fn a_missing_file_counts_as_removed() {
    assert!(FileSystem::remove(&at(&temporary(), "a")));
}

#[test]
fn removes_a_broken_symlink() {
    let directory = temporary();
    symlink(at(&directory, "nowhere"), at(&directory, "a")).unwrap();
    assert!(FileSystem::remove(&at(&directory, "a")));
    assert!(names_in(&directory).is_empty());
}

#[test]
fn never_removes_a_directory_or_a_symlink_to_one() {
    let directory = temporary();
    fs::create_dir(at(&directory, "a")).unwrap();
    symlink(at(&directory, "a"), at(&directory, "link")).unwrap();
    assert!(!FileSystem::remove(&at(&directory, "a")));
    assert!(!FileSystem::remove(&at(&directory, "link")));
    assert_eq!(names_in(&directory), ["a", "link"]);
}

#[test]
fn renames_a_file_into_new_directories() {
    let directory = temporary();
    fs::write(at(&directory, "a"), "text").unwrap();
    assert!(FileSystem::rename(
        &at(&directory, "a"),
        &at(&directory, "b/c/a")
    ));
    assert_eq!(names_in(&directory), ["b"]);
    assert_eq!(fs::read_to_string(at(&directory, "b/c/a")).unwrap(), "text");
}

#[test]
fn does_not_rename_onto_what_exists() {
    let directory = temporary();
    fs::write(at(&directory, "a"), "a").unwrap();
    fs::write(at(&directory, "b"), "b").unwrap();
    symlink(at(&directory, "nowhere"), at(&directory, "broken")).unwrap();
    assert!(!FileSystem::rename(
        &at(&directory, "a"),
        &at(&directory, "b")
    ));
    assert!(!FileSystem::rename(
        &at(&directory, "a"),
        &at(&directory, "broken")
    ));
    assert_eq!(fs::read_to_string(at(&directory, "a")).unwrap(), "a");
    assert_eq!(fs::read_to_string(at(&directory, "b")).unwrap(), "b");
}

#[test]
fn removes_a_directory_with_what_it_holds() {
    let directory = temporary();
    fs::create_dir_all(at(&directory, "a/b")).unwrap();
    fs::write(at(&directory, "a/b/c"), "").unwrap();
    assert!(FileSystem::remove_directory(&at(&directory, "a")));
    assert!(names_in(&directory).is_empty());
}

#[test]
fn a_missing_directory_counts_as_removed() {
    assert!(FileSystem::remove_directory(&at(&temporary(), "a")));
}

#[test]
fn never_removes_a_file_or_a_symlink_as_a_directory() {
    let directory = temporary();
    fs::create_dir(at(&directory, "a")).unwrap();
    fs::write(at(&directory, "file"), "").unwrap();
    symlink(at(&directory, "a"), at(&directory, "link")).unwrap();
    assert!(!FileSystem::remove_directory(&at(&directory, "file")));
    assert!(!FileSystem::remove_directory(&at(&directory, "link")));
    assert_eq!(names_in(&directory), ["a", "file", "link"]);
}

#[test]
fn is_file_follows_a_symlink() {
    let directory = temporary();
    fs::write(at(&directory, "file"), "").unwrap();
    fs::create_dir(at(&directory, "a")).unwrap();
    symlink(at(&directory, "file"), at(&directory, "link")).unwrap();
    assert!(FileSystem::is_file(&at(&directory, "file")));
    assert!(FileSystem::is_file(&at(&directory, "link")));
    assert!(!FileSystem::is_file(&at(&directory, "a")));
    assert!(!FileSystem::is_file(&at(&directory, "missing")));
}

#[test]
fn lists_names_sorted_without_hidden_ones() {
    let directory = temporary();
    for name in ["b", "a", ".hidden"] {
        fs::create_dir(at(&directory, name)).unwrap();
    }
    for name in ["z.txt", "y.txt", ".x"] {
        fs::write(at(&directory, name), "").unwrap();
    }
    let path = at(&directory, "");
    assert_eq!(FileSystem::directories(&path), ["a", "b"]);
    assert_eq!(FileSystem::files(&path), ["y.txt", "z.txt"]);
}

#[test]
fn lists_what_a_symlink_points_to_and_leaves_out_a_broken_one() {
    let directory = temporary();
    fs::create_dir(at(&directory, "a")).unwrap();
    fs::write(at(&directory, "file"), "").unwrap();
    symlink(at(&directory, "a"), at(&directory, "a-link")).unwrap();
    symlink(at(&directory, "file"), at(&directory, "file-link")).unwrap();
    symlink(at(&directory, "nowhere"), at(&directory, "broken")).unwrap();
    let path = at(&directory, "");
    assert_eq!(FileSystem::directories(&path), ["a", "a-link"]);
    assert_eq!(FileSystem::files(&path), ["file", "file-link"]);
}

#[test]
fn a_missing_directory_lists_nothing() {
    let directory = temporary();
    let path = at(&directory, "a");
    assert!(FileSystem::directories(&path).is_empty());
    assert!(FileSystem::files(&path).is_empty());
}

fn watch(path: &str, compare_content: bool) -> Watch {
    Watch {
        paths: vec![path.to_string()],
        compare_content,
        states: vec![state_of(path, compare_content)],
    }
}

#[test]
fn a_new_size_or_time_is_a_change_once() {
    let directory = temporary();
    let path = at(&directory, "a");
    fs::write(&path, "text").unwrap();
    let mut watch = watch(&path, false);
    assert!(watch.changed_paths().is_empty());
    set_modified(&path, 1_000);
    assert_eq!(watch.changed_paths(), [path.as_str()]);
    assert!(watch.changed_paths().is_empty());
    fs::write(&path, "longer text").unwrap();
    set_modified(&path, 1_000);
    assert_eq!(watch.changed_paths(), [path.as_str()]);
}

#[test]
fn comparing_content_ignores_a_new_time() {
    let directory = temporary();
    let path = at(&directory, "a");
    fs::write(&path, "same").unwrap();
    let mut watch = watch(&path, true);
    fs::write(&path, "same").unwrap();
    set_modified(&path, 1_000);
    assert!(watch.changed_paths().is_empty());
    fs::write(&path, "diff").unwrap();
    set_modified(&path, 1_000);
    assert_eq!(watch.changed_paths(), [path.as_str()]);
}

#[test]
fn appearing_and_disappearing_are_changes() {
    let directory = temporary();
    let path = at(&directory, "a");
    let mut watch = watch(&path, false);
    fs::write(&path, "").unwrap();
    assert_eq!(watch.changed_paths(), [path.as_str()]);
    fs::remove_file(&path).unwrap();
    assert_eq!(watch.changed_paths(), [path.as_str()]);
}

fn watch_command(path: &str) -> Command {
    Command::Watch {
        key: "key".to_string(),
        paths: vec![path.to_string()],
        compare_content: false,
    }
}

#[test]
fn a_new_watch_starts_from_what_is_there() {
    let directory = temporary();
    let path = at(&directory, "a");
    fs::write(&path, "text").unwrap();
    let mut watches = HashMap::new();
    apply(watch_command(&path), &mut None, &mut watches, None);
    let watch = watches.get_mut("key").expect("a watch");
    assert!(watch.changed_paths().is_empty());
}

#[test]
fn watching_the_same_paths_again_keeps_what_it_saw() {
    let directory = temporary();
    let path = at(&directory, "a");
    fs::write(&path, "text").unwrap();
    let mut watches = HashMap::new();
    apply(watch_command(&path), &mut None, &mut watches, None);
    fs::write(&path, "longer text").unwrap();
    apply(watch_command(&path), &mut None, &mut watches, None);
    let watch = watches.get_mut("key").expect("a watch");
    assert_eq!(watch.changed_paths(), [path.as_str()]);
}

#[test]
fn unwatching_forgets_the_watch() {
    let directory = temporary();
    let mut watches = HashMap::new();
    apply(
        watch_command(&at(&directory, "a")),
        &mut None,
        &mut watches,
        None,
    );
    apply(
        Command::Unwatch("key".to_string()),
        &mut None,
        &mut watches,
        None,
    );
    assert!(watches.is_empty());
}
