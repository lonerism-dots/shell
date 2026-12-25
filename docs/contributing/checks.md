# Checks

Run `cargo ci` commands from the sibling `ci/` repository. Before you send a change, run the checks for every area it touches. A check that needs the plugin builds it first.

| Changed area | Run | Needs |
|---|---|---|
| Anything | `cargo ci -R shell` | what those commands need |
| A C++ file, `.clang-tidy` | `cargo ci -R shell/cpp-lint` | `clang-tidy` |
| A Rust file, a `Cargo.toml` | `cargo ci -R shell/rust-lint shell/rust-test shell/qml-test shell/code-format` | |
| A `.frag` under `qml/` | `cargo ci -R shell/shaders-lint` | Qt Shader Tools |
| QML or JavaScript under `qml/` | `cargo ci -R shell/qml-lint` | Qt 6's `qmllint` |
| QML tests, or the shell and configuration they exercise | `cargo ci -R shell/qml-test` | Quickshell, Qt 6's QtTest QML module and GNU `timeout` |
| A C++, QML or Rust file, `.clang-format`, `.qmlformat.ini` | `cargo ci -R shell/code-format` | `clang-format`, Qt 6's `qmlformat` |
| A `.sh` file | `cargo ci -R shell/scripts-lint` | `shellcheck` |
| `.github/` | `cargo ci -R shell/workflows-lint`, and `.github/scripts/release-notes.sh <version>` for the release notes | `actionlint` |
| Documentation | make sure its paths and examples still work | |
| A commit subject or a pull request title | `../.github/scripts/check-subject.sh .github/scopes.txt '<subject>'` from `shell/` | |
| Anything | read the whole diff | |

`clang-format -i <file>` fixes a C++ file's formatting, and `qmlformat -i <file>` fixes a QML file's. It has to be Qt 6's `qmlformat`, so if Qt 5's comes first on your `PATH`, call Qt 6's by its full path.

Adding a tool, a build step or a test suite? Its row goes into this table in the same commit.

`cargo ci -R shell/rust-test shell/qml-test` runs the Rust and QML suites. Use `cargo ci -Rf <filter> shell/rust-test` to run matching Rust tests. QML tests in `tests/auto/` run in Quickshell with Qt's offscreen platform and temporary config directories. A TOML file next to a QML test with the same base name supplies that test's user configuration.

To have the format, script, shader and workflow checks run by themselves, keep the organization’s `.github` repository next to the shell repository and point Git at its hooks:

```sh
git config --local core.hooksPath ../.github/hooks
```

Before each commit, the hooks run those checks on the files the commit carries. On `master`, they check the subject too.

## On GitHub

Build, Check formatting, Lint code and Test call the shared CI workflow on every push to `master` or a release branch and on every pull request. On a pull request, CI selects targets affected by the changed files using `.ci/manifest.toml`. Build compiles the plugin and verifies the compiled shaders against their sources. Check PR validates the title. Run Create release by hand.

The target jobs build their environment from `.ci/Dockerfile`. A package a check starts to need goes into that file.
