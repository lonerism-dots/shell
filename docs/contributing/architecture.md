# Architecture

Lonerism is a desktop shell for [Hyprland](https://hypr.land), built on [Quickshell](https://quickshell.org). This page is a map: where things live, and what may depend on what. For how a part works, read its code.

## Map

```text
shell/
├── qml/              - what Quickshell runs
│   ├── shell.qml     - starts the core
│   ├── modules/      - everything on screen
│   │   └── core/     - the windows on each screen and the surface they draw
│   ├── components/   - interface pieces several modules share
│   ├── services/     - what modules take from the system
│   └── assets/       - non-qml files the shell loads
├── plugin/           - system access Quickshell doesn't give, in Rust with a C++ bridge to Qt
├── default/          - the defaults the user's configs override, one directory per program
├── assets/           - the default font
├── tests/            - the tests
├── tools/            - development scripts and Git hooks
├── .ci/              - shell checks, tests and builds
├── docs/             - these pages
└── VERSION           - the version
```

## Dependencies

Modules get at the system through services, and services through Quickshell or the plugin:

```text
modules ──→ components ──→ services ──→ Quickshell, plugin (Lonerism)
   │                          ↑
   └──────────────────────────┘
```

| A file in | May import |
|---|---|
| `qml/modules/` | other modules, components and services, plus `Quickshell` and `Quickshell.Wayland` for windows |
| `qml/components/` | other components and services |
| `qml/services/` | other services, any Quickshell module, and the plugin |

Qt's own modules, like `QtQuick`, are open to every file.

Modules and components never touch the system themselves: no processes, files, sockets or D-Bus. Whatever they need, a service gives them. Services use each other through the same public API modules use.

## Paths and Screens

- There are no absolute paths. Every directory outside the repository comes from `qml/services/Paths.qml`, and the shell's own files from `Quickshell.shellDir`. No other file reads an XDG variable or `HOME`, and `Paths` takes the directories from Qt's `StandardPaths`, with no fallbacks of its own.
- The shell runs on any number of screens, at any resolution and scale. Lengths are logical pixels, and the compositor applies the scale. Nothing is laid out from a reference resolution or from the first screen.
- Without an optional dependency, only the feature that needs it goes away. The rest keeps working, and the absence goes to the log once.

## Layers

Everything you see goes through four layers, and each owns its part. A defect gets fixed in the layer that causes it, not where it shows. A workaround one layer over breaks the next time the real cause changes.

| Layer | Owns | Where |
|---|---|---|
| Compositor configuration | layer rules, blur, `ignore_alpha` and layer animations, written by the user and never edited by the shell | the user's Hyprland config |
| Window | the layer-shell layer, anchors, exclusive zone, input mask, namespace, and the layer rule for its own blur and `ignore_alpha`, set at runtime | `qml/modules/core/` |
| Surface | shape, fill, clipping and geometry, drawn in QML or a shader | `qml/modules/core/surface/` and the shaders |
| Content | layout, text, icons and state | the modules and their services |

## Modules

- Only `core/` creates windows. Everything else on screen is an item on the surface. A module that needs a window of its own, below the other windows like a wallpaper or above everything like a lock screen, is a change to `core/` and starts as an issue.
- `core/` meets the other modules in two files only. `qml/modules/core/Ui.qml` is the one file in it that imports them, and `CoreTokens.qml` is the one file of it they read. Of all the modules, `qml/shell.qml` imports only `core/`.
- Start a new bar item from `qml/modules/bar/end/PowerStatus.qml`.
- Values several files of a module share go in its `<Name>Tokens.qml`. One module reads another's tokens only to stay in step with it, the way `qml/modules/frame/FrameTokens.qml` reads the bar's thickness so the frame never outgrows the bar.

## Services and the Plugin

- Every service is a Quickshell `Singleton` in `qml/services/`.
- Reach for a Quickshell module first. When none does the job, write it in the plugin. Run an external program only when neither can, and parse its output in the plugin, not in QML. The `Compositor` service, for one, talks to Hyprland's socket through the plugin's `Compositor` type instead of running `hyprctl`.
- The plugin knows nothing about the shell. It reads no shell path, setting or environment variable by itself and gets what it needs as properties from its service. It builds without Quickshell.
- A service imports the plugin as `import Lonerism as Plugin` and writes its types as `Plugin.<Type>`, since a plugin type can have the same name as a service.
- Start a new plugin type from `plugin/src/system/file_system.rs` and its `-- FileSystem --` subsection in `plugin/Bridge.h`, `plugin/Bridge.cpp` and `plugin/src/bridge.rs`.
- Problems the user should know about go through `Reporter`, with their words in `qml/assets/messages.json`, never through `console.warn` or a custom-implemented notify-send. The words aren't technical: they're for someone who doesn't know how the shell works inside.
- The plugin writes nothing to the shell's log. The log is for Quickshell, QML and Qt.
- The plugin catches a panic where it happens. The type then recovers by itself or answers with an explicit error.

## Config Keys

Each key is read with `Config.value` in exactly one place, by its full name, and other files get it from there.

- A key exists only if it changes something the user can see, or holds the user's choice for a behavior that's switched off for now.
- When all keys of a section set up one behavior, `enabled` can turn it off. When the behavior shows in several places, each place gets its own key too, and the behavior shows only where both keys are on.
- Many independent keys beat a curated preset. Every part the shell draws has its own switch.
- A key's name makes sense without reading the code behind it.
- A key that takes a path gets it from `Paths.absoluteFilePath`, so every such key accepts the same forms.
- The proportions the design is built on are tokens in the code, not keys.

## Themes

- Every color comes from a `Theme` role. Nothing hardcodes, lightens, darkens or invents a color where it's used.
- Every app takes a theme's colors through a template, Lonerism included. Without a template, an app gets no theme, and Lonerism takes its colors from `qml/assets/fallback-theme.toml`.
- Themes are extensions. The extension service reads their common metadata and availability. The theming service owns the theme-specific manifest fields and applies the theme.
- `schemaVersion` goes up only for a change older shells can't read. An extension without it isn't applied.

## Motion

Everything moves on springs, and springs are defined only in `qml/components/motion/Motion.qml`. That keeps motion one language across the whole shell.

## Shaders

At zero progress, a shader effect leaves the item looking exactly as it does without the effect.
