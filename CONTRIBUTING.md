# Contributing to Lonerism

Thank you for looking into Lonerism. This page explains how the repository is laid out, how its parts work together and the conventions we keep, so that a change fits in without surprises.

Lonerism is a desktop shell for Hyprland built on Quickshell. The repository is `lonerism`; the program is `lonerism`, which names its directories, such as `~/.config/lonerism/`.

For a small fix, [Running](#1-running), [Checks](#7-checks) and [Commits and Branches](#8-commits-and-branches) are enough; the rest is there when you need it.

1. [Running](#1-running) — build, run, logs and rigs
2. [Design](#2-design) — the layout of the repository and how its parts depend on each other
3. [Paths, Screens and Dependencies](#3-paths-screens-and-dependencies)
4. [Values and Tokens](#4-values-and-tokens) — named values and config keys
5. [Code Style](#5-code-style) — comments, files, QML, C++, shaders, scripts, user files, markers
6. [Debugging](#6-debugging) — what each layer on the way to the screen owns
7. [Checks](#7-checks)
8. [Commits and Branches](#8-commits-and-branches) — and what stays out of a public history

## 1. Running

Build the backend, then start the shell by path:

```sh
cmake --preset default
cmake --build --preset default
QML2_IMPORT_PATH=$PWD/bin/qml qs -p $PWD/shell
```

`tools/build-backend.sh [preset]` builds only the QML module, without the tests, and `tools/build-shaders.sh` the shaders.

Every `qs` command takes the shell directory, including the log:

```sh
qs log -p <repo>/shell -t 250 --no-color
```

A shader or backend change needs a restart; hot reload does not pick up a `.qsb` or the backend plugin.

`tests/check-rig.sh <Name>` runs a rig from `tests/rigs/` outside the shell and prints what it measures; `tests/check-rig.sh --screen <Name>` shows it in a window, such as `Morph` for a shape's motion.

## 2. Design

New modules, directories, backend types, public contracts and file formats are easiest to agree on before they are written, so please open an issue or a draft first.

A public contract is anything another part of the shell or a user file relies on: a property, signal or function called from another module, a config key, a theme file, the command palette's package API, an IPC target, a file format.

### Layout

```text
lonerism/
├── shell/            — what Quickshell runs: qs -p shell/
│   ├── shell.qml     — only composes: the core, background modules, shortcuts
│   ├── modules/      — what is on screen, one directory per module
│   ├── components/   — interface pieces several modules use, and the motion system
│   ├── services/     — QML singletons over Quickshell or the backend: the API of modules and packages
│   └── assets/       — shaders with their .qsb, images, the words of messages to the person
├── backend/          — the C++ QML module the services stand on
├── docs/             — the documentation
├── default/          — the defaults: the shell's config and themes, Hyprland's config
├── config/           — the person's own files as they are first given, one directory per program, handed out to the config directory
├── assets/           — files the repository uses as they are
├── VERSION           — the version, which CMake reads
├── tools/            — the scripts that build the backend, the shaders and the rigs' module tree
├── tests/            — the backend's tests, the checks and the rigs, each check-*.sh at its root
├── bin/              — the backend's QML module the shell runs with, untracked
└── .cache/           — the rest of the build and the rigs' module tree, untracked
```

Dependencies run one way: `modules` → `components`, `services`; `services` → the backend module, Quickshell; `components` → `services`. Modules are joined by hierarchy: `modules/core` holds the surface, and the surface's `SurfaceZone.qml` is the only file that names the parts on it. A part imports the surface's contracts and reads another module's `Tokens` only to stay in sync with it. Nothing outside `modules` imports a module, and only `services` import the backend module.

A module never talks to the system itself: no process, file, socket or D-Bus call is made from `modules/` or `components/`. When a module needs something the services do not give yet, the ability is added to the backend (or taken from a Quickshell module) and exposed through a service, so every module and package uses the same API.

**Core.** `modules/core/` holds one layer window per screen: its layer, its input mask, its exclusive zones and the blur the compositor draws under it. A module never creates a window of its own.

**Surface.** `modules/core/surface/` is the one surface on a screen. What stands on it is a panel or a popup: a panel stays and takes room along an edge, so the windows keep clear of it; a popup comes and goes and grows into the opening without moving them. Each panel, such as the frame or the bar, gives the surface its insets, how far it reaches in from each edge; the surface takes the thickest panel on each edge, leaves the opening inside for the windows and draws everything as one shape. The opening has a rounded corner between two edges with a band and, with `[surface] panelCorners`, where a band meets a bare edge. `Surface.qml` and `SurfaceController.qml`, which holds the surface's state, name no part; `SurfaceZone.qml` lists the parts and places each on its edge. A fullscreen window takes the panels off the screen on one spring; the exclusive zones stay. The person chooses the layout's orientation: the bar stands on the side it names, a popup has a home place, and one on that side stands on the mirrored place. One popup is open at a time. Notifications and the OSD are overlays: a popup neither closes nor moves them.

**Motion.** Everything moves on springs. `components/motion/Motion.qml` names the springs, each a perceptual duration and a bounce as SwiftUI's `Spring(duration:bounce:)`, and the strengths of a shape's stretch and blend. `Spring.js` solves a spring exactly, so a path does not depend on the frame rate. `Animatable.qml` moves one value on a spring and keeps its velocity when its target changes; `FrameTicker.qml` steps every moving value on the same frame. `components/Morph.qml` moves a shape on a spring, stretches it with its speed and draws up to eleven shapes inside it as one; `components/Blur.qml` draws an item blurred under a mask while it is shown. A spring is always one of `Motion`'s: nothing moves on numbers of its own.

**Backend.** The backend knows nothing about the shell: it reads no shell path, setting or environment variable on its own and receives what it needs through properties from its service. It builds, and its tests run, without Quickshell. Its directories are named for the kind of thing they hold, such as `network/` or `formats/`. A type is named for what it is; a type a service stands on is named `<Name>Backend`. A kind that can have several implementations has one contract its service calls and one type per implementation, named `<Kind><Implementation>`.

**Themes.** A theme is a directory with `manifest.json` (name, version, scheme `light` or `dark`, schemaVersion, optionally author and description) and its files. `schemaVersion` rises only with a change older shells cannot read; a theme without it or of a newer schema is not applied. A new role has a value for a theme that does not give it, so that it needs no new schema. The shell's themes are in `default/themes/`, a person's own in `~/.config/lonerism/themes/`. `colors.toml` gives each color role a tone by name, or a tone with an alpha as `{ tone, alpha }`, under `[roles]`, and defines the tones it uses under `[palette]`. `services/Theme` gives the roles as colors, grouped as `content`, `backdrop`, `accent` and `critical`.

**Packages.** The command palette's packages are the only extension point. A package imports from the shell only `qs.services` and `qs.components`.

## 3. Paths, Screens and Dependencies

- There are no absolute paths. User directories come from the XDG variables with their standard fallbacks; the shell's own files come from `Quickshell.shellDir`.
- `Quickshell.shellDir` is the path the shell was started with and does not resolve symbolic links, so an installed shell is reached through a link to the repository root, never through a link to `shell/`.
- The shell works on any number of screens, at any resolution and output scale. Lengths are logical pixels and the compositor applies output scaling; no layout is derived from a reference resolution or from the first screen.
- A missing optional dependency disables only the feature that needs it; the rest keeps working, and the absence is logged once.
- System state comes from a Quickshell module when one provides it, otherwise from a service over a backend type. An external program is started only when neither can provide the result, and its output is parsed in the backend, not in QML.

## 4. Values and Tokens

- Every length, duration, opacity, color and count that shapes the interface has a name. Literal numbers in QML are kept to structural arithmetic such as `0`, `1` or halving.
- A value is named by its owner: `components/` for values shared across the interface, a module for its own. A module's value that several of its files use lives in its `<Name>Tokens.qml`, such as `BarTokens.qml`; one only a single file uses sits at the top of that file.
- Springs are named only in `components/motion/Motion.qml`.
- Two values share a name only when they must change together; being equal is not enough.
- A value of one unit is derived from a value of another unit only when the relation is physical, and the relation is stated where it is written.
- Colors come only from the theme's roles; no color is written, lightened, darkened or introduced where it is used.
- Icons are Material Symbols Rounded.
- Lengths are rounded to whole logical pixels where they are defined.
- A length centered in another is that length less two equal whole margins, rounded half down, so it sits on whole pixels on both sides.

### Config

- A config key exists only where it has a result a person can see, or keeps a choice for when the behaviour it belongs to is turned back on. A section whose keys all configure one behaviour may turn it off with `enabled`; where the behaviour shows on several surfaces, each of them also has its own key, and it shows only where both are on.
- We prefer many independent keys to a curated preset; every surface the shell draws can be turned off on its own.
- A key's name explains itself without reading the code that uses it.
- A config key and a design token are different things: a proportion the interface is built on stays a token.

## 5. Code Style

Code, identifiers, comments, keys, commit messages and documentation are in English.

`.editorconfig` sets the character set, line endings and indentation. Markdown is not wrapped by hand: a paragraph or a list item stays on one line. Comments wrap at 80 columns, which `.editorconfig` cannot express.

### Comments

Comments are rare. Each one states a fact about the code that the code cannot show — a unit, a constraint, a reason that is not obvious, a link to another file — in one or two lines. A comment describes the code as it is, not the discussion or the search that led to it, and claims only what was measured, tested or read in a source.

### File Organization

- Each component or module is responsible for one coherent part of the system. State ownership, system integration, data transformation and presentation are kept apart when they can have stable interfaces between them.
- A long file is a hint, not a rule; please don't split a file into fragments only to make it shorter.
- Giving a file a new responsibility is a structure change, like a new module.
- Extending an existing boundary is preferred over a parallel hierarchy.

### QML and JavaScript

- `id: root` names a component's root when it needs an ID.
- Dependencies are declared with `required property`; derived state callers must not assign is `readonly property`.
- Mutable state lives next to its owner, with one source of truth; presentation renders state and does not own a competing copy.
- Declarative bindings are kept; an imperative assignment to a bound property replaces the binding on purpose only.
- An explicit state with a clear priority is preferred over several booleans that can contradict each other.
- `Loader`, signal connection, timer and asynchronous callback lifetimes are checked.
- Type and import errors are not hidden behind loosely typed indirection.

### C++ and Qt

- Each backend type has one public responsibility, in its own header and source file, with its test in `tests/backend/<dir>/tst_<Type>.cpp`.
- Each type is exposed to QML with `QML_ELEMENT` or `QML_SINGLETON`; nothing is registered by hand.
- System calls, sockets, polling, command-output parsing and structured file parsing belong in the backend; interface composition and presentation state stay in QML.
- Nothing blocks the thread that draws.
- External input is validated, and errors are returned explicitly instead of fallback data made up in silence.
- A change to a public property, signal, invokable, enum or model role needs a search through all its QML and C++ consumers.

### GLSL and QSB Files

- Each `.frag` or `.vert` source is kept in step with its tracked `.qsb`.
- Uniform order and types match the `ShaderEffect` properties and the vertex and fragment layouts.
- Non-obvious geometry states its coordinate space.
- An effect at zero progress renders the same silhouette as no effect at all.

### Shell Scripts

- Bash with `set -euo pipefail`.
- Path and argument expansions are quoted.
- Temporary directories come from `mktemp` and are removed by a scoped trap.
- Destructive targets are resolved before acting, and unexpectedly broad paths are rejected.

### User Files

- The shell never writes over a file a person may have edited, except to carry out what they did in the interface, and then changes only the keys that action concerns. It creates a file only when it is missing and a feature needs to write it.
- User directories are not created just because a default setting mentions them.
- Every external file is validated before it replaces the last known good state; an invalid value is reported and does not take effect.
- A config key is read through `Config.value("key", rules)`, with its name written out, in exactly one place, which also states what the key takes.
- A problem the person should know of goes through `Reporter`, in the words of `assets/messages.json`, not straight to `console.warn`. `report` is for what the person must see now, in a notification and the log; `log` is for what they must be able to find but need not see now, in the log alone. A kind of problem with several messages has its own category; a single message goes in `other`.

### Code Markers

Markers flag places that need attention later. A marker that asks for an action is written in capitals; one that describes a state has only its first letter capital. Please use the narrowest one that fits, after the language's comment token.

- **`#TODO`** — planned work not done yet, with what remains.
- **`#FIXME`** — a known defect with a known correction not applied yet.
- **`#Debug`** — temporary debugging or instrumentation, with why it is there and when it goes.
- **`#Warning`** — non-obvious behavior, or a way a careless change can break the code around it.
- **`#Error`** — a known defect whose cause or correction is not understood yet, with what fails and what has been ruled out.
- **`#HACK`** — a workaround for behavior that cannot be fixed where it lives (another program, a library, Quickshell, the compositor), with why and when it can go.
- **`#REVIEW`** — a place to reconsider as a whole later, with what to review and by what measure.

Every marker but `#Warning` is something that will be removed: a marker nothing will remove is just a comment. When several places wait for the same change, they share a topic in parentheses, such as `#TODO (logs)`, so that one search finds them all. A topic is one short lowercase word.

## 6. Debugging

We fix a defect at its cause, in the layer that causes it, rather than where its symptom shows or at the event that sets it off. A compensation elsewhere breaks with the next change to the real layer.

What reaches the screen passes through these layers, each owning its part:

1. **Compositor configuration:** layer rules, blur, `ignore_alpha`, layer animations. This is the user's own configuration, which the shell itself never edits, except the blur of its own layers, which follows the surface's opacity and `[surface] blur` and is set through the compositor's IPC while the shell runs.
2. **Window:** layer-shell layer, anchors, exclusive zone, input mask, namespace.
3. **Surface:** shape, fill, clipping and geometry drawn in QML or a shader.
4. **Content:** layout, text, icons and state.

To test what the shell writes, start it with `XDG_CONFIG_HOME`, `XDG_STATE_HOME` and `XDG_CACHE_HOME` pointed at a scratch directory, so nothing touches your real configuration.

## 7. Checks

Please run the checks for the area you changed:

| Changed area | Checks |
|---|---|
| Motion (`shell/components/motion/`, `shell/components/Morph.qml`, `shell/components/Blur.qml`) | `tests/check-rig.sh Springs`; `tests/check-rig.sh Morph`; `tests/check-rig.sh Blur`: the printed numbers match the springs and stretch they come from, and a hidden blur draws nothing |
| Backend | `tests/check-backend.sh` |
| Config (`shell/services/Config.qml`, `shell/services/Reporter.qml`, `default/config.toml`, a `Config.value` call) | `tests/check-config.sh`, after the build |
| Themes (`shell/services/Theme.qml`, `default/themes/`) | `tests/check-theme.sh`, after the build |
| Shader | `tools/build-shaders.sh`; the rebuilt `.qsb` goes in the same commit as its `.frag` |
| Shell script | `bash -n <changed.sh> [...]`; `shellcheck <changed.sh> [...]` |
| Any text change | links, paths, examples and generated references still hold |
| Any change | `git diff --check` and a look over the final diff |

A change that adds a tool, a build step or a test suite adds its row here in the same commit.

## 8. Commits and Branches

- Commits follow Conventional Commits with an English imperative subject, as short and plain as possible: `<type>[optional scope]: <description>`.
- Types: `fix`, `feat`, `refactor`, `docs`, `test`, `style`, `perf`, `build`, `ci`, `chore`, `revert`, chosen by the main visible result.
- One complete concern per commit. Generated files go in the same commit as their source.
- A commit describes its net change, not the steps taken to reach it, and mentions no bug that existed only before it was committed.
- A commit has a subject and, as a rule, no body; a body of a line or two is written only when the subject cannot say what changed.

The default branch is `master` and stays usable. A branch is named `<kind>/<topic>`, with kinds `feature`, `fix`, `refactor`, `experiment` and `docs`, and a topic of a few words in kebab case naming what the change is about. A branch carries one concern, starts from `master` unless it needs code that exists only on another branch, and is merged with a merge commit (`--no-ff`).

### What Stays Out

Everything here is public, so please keep anything personal out of code, comments, documentation, tests and commit messages: no paths of a particular machine, no references to unrelated projects, no one's real data.
