# Checks

Before you send a change, run the checks for every area it touches. A check that needs the plugin builds it first.

| Changed area | Run | Needs |
|---|---|---|
| Anything | `cargo ci`, which runs every `cargo ci` command below | what those commands need |
| A C++ file, `.clang-tidy` | `cargo ci --check cpp` | `clang-tidy` |
| A Rust file, a `Cargo.toml` | `cargo ci --check rust`, `cargo ci --test` and `cargo ci --check format` | |
| A `.frag` under `shell/` | `cargo ci --check shaders` | Qt Shader Tools |
| QML or JavaScript under `shell/` | `cargo ci --check qml` | Qt 6's `qmllint` |
| QML tests, or the shell and configuration they exercise | `cargo ci --test qml` | Quickshell, Qt 6's QtTest QML module and GNU `timeout` |
| A C++, QML or Rust file, `.clang-format`, `.qmlformat.ini` | `cargo ci --check format` | `clang-format`, Qt 6's `qmlformat` |
| A `.sh` file | `cargo ci --check scripts` | `shellcheck` |
| `.github/` | `cargo ci --check workflows`, and `.github/scripts/release-notes.sh <version>` for the release notes | `actionlint` |
| `flake.nix`, `flake.lock`, `nix/` | `nix flake check` and `nix build`, or the Package (Nix) job on GitHub | Nix |
| Documentation | make sure its paths and examples still work | |
| A commit subject or a pull request title | `.github/scripts/check-subject.sh '<subject>'` | |
| Anything | read the whole diff | |

`clang-format -i <file>` fixes a C++ file's formatting, and `qmlformat -i <file>` fixes a QML file's. It has to be Qt 6's `qmlformat`, so if Qt 5's comes first on your `PATH`, call Qt 6's by its full path.

Adding a tool, a build step or a test suite? Its row goes into this table in the same commit.

`cargo ci --test` runs the Rust and QML suites. Use `cargo ci --test rust -- <filter>` to run matching Rust tests. QML tests in `tests/auto/` run in Quickshell with Qt's offscreen platform and temporary config directories. A TOML file next to a QML test with the same base name supplies that test's user configuration.

To have the format, script, shader and workflow checks run by themselves, point git at the repository's hooks:

```sh
git config core.hooksPath tools/git-hooks
```

Before each commit, the hooks run those checks on the files the commit carries. On `master`, they check the subject too.

## On GitHub

Every push to `master` or a release branch, and every pull request, runs the Build, Test, Lint and Check formatting workflows. On a pull request, they run only for the areas the pull request changes. The Check pull request workflow checks its title. Release notes run only by hand.

The jobs that build and check the code run in an image built from `tools/ci/Dockerfile` every week, and Package (Nix) runs with Nix. A package a check starts to need goes into that file in a commit of its own on `master`, before the check uses it.
