# Checks

Before you send a change, run the checks for every area it touches. "After the build" means after [Building the Plugin](building.md#building-the-plugin).

| Changed area | Run | Needs |
|---|---|---|
| A C++ file, `.clang-tidy` | `tests/check-cpp.sh`, after the build | `clang-tidy` |
| A Rust file, a `Cargo.toml` | `cargo fmt --check` and `cargo clippy` | |
| A `.frag` under `shell/` | `tests/check-shaders.sh` | Qt Shader Tools |
| QML or JavaScript under `shell/` | `tests/check-qml.sh`, after the build | `jq` |
| A C++ or QML file, `.clang-format`, `.qmlformat.ini` | `tests/check-format.sh` | `clang-format` |
| A shell script | `tests/check-scripts.sh` | `shellcheck` |
| `.github/` | `tests/check-workflows.sh`, and `.github/scripts/release-notes.sh <version>` for the release notes | `actionlint` |
| `flake.nix`, `flake.lock`, `nix/` | `nix flake check` and `nix build`, or the Package (Nix) job on GitHub | Nix |
| Documentation | make sure its paths and examples still work | |
| A commit subject or a pull request title | `.github/scripts/check-subject.sh '<subject>'` | |
| Anything | read the whole diff | |

`clang-format -i <file>` fixes a C++ file's formatting, and `qmlformat -i <file>` fixes a QML file's. It has to be Qt 6's `qmlformat`, so if Qt 5's comes first on your `PATH`, call Qt 6's by its full path.

Adding a tool, a build step or a test suite? Its row goes into this table in the same commit.

To have the format, script, shader and workflow checks run by themselves, point git at the repository's hooks:

```sh
git config core.hooksPath tools/git-hooks
```

Before each commit, the hooks run those checks on the files the commit carries. On `master`, they check the subject too.

## On GitHub

Every push to `master` or a release branch, and every pull request, runs the Build, Test, Lint and Check formatting workflows. On a pull request, they run only for the areas the pull request changes. The Check pull request workflow checks its title. Release notes run only by hand.
