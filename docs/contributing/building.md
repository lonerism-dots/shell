# Building

This page assumes you have a clone and everything [Installation](../installation.md) lists. Rebuilding shaders also takes Qt Shader Tools, which brings the `qsb` compiler.

## Building the Plugin

Keep the CI repository next to the shell repository. From `ci/`:

```sh
cargo ci -R shell/plugin-build
```

That's a debug build. Cargo builds it in `.cache/cargo`, and `cargo ci` puts the plugin in `bin/qml/Lonerism`, where the shell finds it through `QML2_IMPORT_PATH`. `cargo ci -R shell/plugin-release` builds it optimized.

## Running

From the shell repository, `tools/run.sh` starts the shell in the background. To keep it in your terminal, with its log right there, stop the background one and start it like this:

```sh
qs kill -p "$PWD/qml"
QML2_IMPORT_PATH="$PWD/bin/qml" qs -p "$PWD/qml"
```

Give every `qs` command the shell's directory, so it talks to this instance and leaves any other alone:

```sh
qs log -p "$PWD/qml" -t 250
```

## What Needs a Restart

Quickshell reloads the QML the moment you save it. It doesn't reload a shader or the plugin, so after changing either, stop the shell with `qs kill -p "$PWD/qml"` and start it again with `tools/run.sh`, which rebuilds the plugin first.

Every shader's `.qsb` is in git, so a fresh clone runs without building any. After changing a `.frag`, rebuild them from `ci/`:

```sh
cargo ci -R shell/shaders-build
```
