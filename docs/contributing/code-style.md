# Code Style

Code, identifiers, comments and config keys are in English, with American spelling. `.editorconfig` takes care of the character set, line endings and indentation. `.clang-format` and `.qmlformat.ini` decide how C++ and QML look, and `rustfmt` decides how Rust looks, with its defaults. `cargo ci --check format` checks all three.

The name is `lonerism` in code, paths and comments, and `Lonerism` wherever a name starts with a capital, like the QML module. It's `LONERISM` only where names of that kind are always in caps, like an environment variable: `LONERISM_<NAME>`. Text the user reads says Lonerism.

## Named Values

- Every length, duration, opacity, color and count that shapes the interface has a name. A bare number is only for structural arithmetic: `0`, `1`, halving.
- Two values share a name only when they have to change together. Being equal today isn't enough.
- A value in one unit comes from a value in another only when the two are physically related, and the relation is written down where you derive it.
- Round a length to whole logical pixels where it's defined, the way `Appearance.scaled()` does.
- To center one length inside another, take the same whole-pixel margin off both sides of the outer length, rounding the margin half down. Both edges then fall on whole pixels.

Values the whole interface shares live in `Appearance`.

## Comments

Comments are rare. Each says, in a line or two, something the code can't: a unit, a constraint, a reason that isn't obvious, a link to another file. It describes the code as it is now, not how it got there, and it claims only what someone measured, tested or read in a source.

Wrap comments at 80 columns. `.editorconfig` can't say that, because its `max_line_length` would cover the code too.

No header at the top of a file retelling what the file does, and no comment repeating the line next to it. A person who uses Lonerism is "the user" in comments too.

## Markers

A marker flags a spot that needs attention later. It opens the comment, after the comment token and a space: `// #TODO(popups) ...`. Markers that ask for an action are in all caps, and markers that describe a state have only the first letter capitalized. Pick the most specific one:

| Marker | For |
|---|---|
| `#TODO` | planned work that isn't done yet, and what's left of it |
| `#FIXME` | a known defect whose fix is known but not applied |
| `#REVIEW` | a place to rethink as a whole later: what to look at, and by what measure |
| `#Debug` | temporary debugging or instrumentation: why it's there and when it goes |
| `#Error` | a known defect nobody understands yet: what fails, and what's been ruled out |
| `#Hack` | a workaround for a cause outside Lonerism, like Quickshell or the compositor: why, and when it can go |

A marker that asks for an action names the task, not how to do it. An idea of how fits in a few words at most.

Places waiting for the same change share a topic in parentheses, like `#TODO(popups)`, so one search finds them all. A topic is one short lowercase word anyone gets without context. Look for an existing topic before you make one up: one cause, one topic. Add a topic only when someone will actually search for it.

Example:

```qml
    // #TODO Add a photo of my cat here.
```

## Files

- Each component or module is in charge of one coherent piece of the system.
- Keep state, system access, data transformation and presentation apart wherever a stable interface can sit between them.
- A long file is a hint, nothing more. Don't chop a file into fragments just to make it shorter.
- Giving a file a new job is a structural change, the same as adding a module.
- Stretch an existing boundary before you build a parallel hierarchy next to it.
- A Rust module's unit tests are its child module `tests`, included by `#[cfg(test)] mod tests;` at the end of the module's file, never a block inside that file.

## QML and JavaScript

- A component's root, when it needs an ID, is `id: root`.
- Dependencies are `required property`. Derived state that callers mustn't assign is `readonly property`.
- Members starting with `_` are private to their file.
- Mutable state lives with its owner, in one place. Presentation draws that state and keeps no copy of it.
- Bindings stay declarative. Assigning to a bound property throws its binding away, so do it only on purpose.
- One explicit state with a clear priority beats several booleans that can contradict each other.
- Check the lifetime of every `Loader`, signal connection, timer and asynchronous callback.
- Don't let loose typing hide a type or import error.
- A click target is always a rectangle, never clipped to the rounding of the shape drawn. Clipping only takes area away, and a small target is harder to hit for people with fine motor difficulties ([WCAG 2.2 SC 2.5.8](https://www.w3.org/WAI/WCAG22/Understanding/target-size-minimum.html); the note in [CSS Backgrounds 3, §4.3](https://www.w3.org/TR/css-backgrounds-3/#corner-clipping)).

## The Plugin

- Each type has one public job. Its Rust side is a file of its own under `shell/plugin/src/`, and its C++ side is its subsection in `shell/plugin/Bridge.h` and `Bridge.cpp`.
- The bridge, `shell/plugin/Bridge.h`, `Bridge.cpp` and `src/bridge.rs`, only declares, converts types and forwards one call per QML method, with no branching.
- In the bridge, what Rust implements is in the `rustside` namespace. C++ classes are in no namespace.
- Include a Qt header by the capitalized name, `<QObject>` or `<QtQmlIntegration>`, never by the file name, `<qobject.h>`. `.clang-tidy` flags the file names.
- System calls, sockets, polling, and parsing command output or structured files belong in Rust. Composing the interface and presentation state stay in QML.
- Nothing may block the thread that draws the interface. While it waits, the shell freezes.
- Validate external input, and report a failure as an explicit error, never as made-up fallback data.
- Before you change a public property, signal, invokable, enum or model role, find every QML and C++ consumer of it.
- A test fakes only what lies outside the plugin's Rust side: the C++ side of the bridge and the compositor's sockets.
- A test never reads the machine it runs on: no system path, installed font or running compositor. Its files go in a temporary directory.

## Shaders

- `ShaderEffect` turns a property into a uniform only for [the types it maps](https://doc.qt.io/qt-6/qml-qtquick-shadereffect.html). Arrays aren't among them, so a set of values of one kind becomes separate uniforms: `shape0` through `shape11` in `shell/assets/shaders/morph.frag`.
- You can't call a variable `flat`. It's a GLSL keyword, and `qsb` rejects it with a syntax error.
- Geometry that isn't obvious states its coordinate space, as the comment at the top of `shell/assets/shaders/box.frag` does.

## Shell Scripts

- A script you run directly is Bash and starts with `set -euo pipefail`. A file that gets sourced takes that from the script sourcing it.
- Quote path and argument expansions.
- Get temporary directories from `mktemp`, and remove them with a scoped trap.
- Before a destructive command acts, resolve its target and refuse a path broader than expected.

## User Files

- The shell touches a user's file only when the user did something in the interface that needs it, and then changes only the keys that action is about. If the file doesn't exist yet, the shell creates it.
- A default setting mentioning a directory is no reason to create it.
- Validate an external file before it's used. An invalid value is reported, as [Services and the Plugin](architecture.md#services-and-the-plugin) says, and never applied: the default takes its place.
