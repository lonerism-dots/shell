# Agent Workflow

This file defines how coding agents work in this repository. It is an operational contract: follow it before editing code, documentation, generated artifacts, configuration or Git history.

Lonerism is a desktop shell for Hyprland built on Quickshell. The repository is `lonerism`; the program is `lonerism`, which names its directories, such as `~/.config/lonerism/`.

## 1. Read Before Working

Before the first repository action in a session:

1. Find the repository root and read every `CLAUDE.md` from the root to the working directory. A deeper file may add narrower rules.
2. Run `git status --short`. Existing changes belong to the user unless the current task establishes otherwise.

The current implementation is the source of truth for project behavior. Names and comments are useful context, but they do not prove what code does. Inspect definitions, callers and runtime wiring before changing them.

## 2. Design Before Implementation

Structure is agreed before it is written. A new module, directory, backend type, public contract or file format starts as a proposal that names the files, what each one owns, the interfaces between them and what they depend on. The proposal shows the structure as a tree, with what each part owns beside it. Implementation starts after the user approves the proposal.

A public contract is anything another part of the shell or a user file relies on: a property, signal or function called from another module, a config key, a theme file, the command palette's package API, an IPC target, a file format.

Do not present an undecided part of the design as settled and do not fill it with an invented answer. Name it as open and ask.

### Checking Ideas

An idea is a proposal that changes the shell or how it is built: an implementation, a UI or UX feature, or something new. A request about how the agent works, a question, a defect report and a choice between options already checked are not ideas; the fix proposed for a defect is one. A trivial idea is not checked.

Every idea is checked before it is accepted, the agent's and the user's alike:

1. What will a person see after doing this, and is it what they expect from what they did?
2. Does it follow the rule the shell already has for the same thing, or add a second rule?
3. Does it hold in every state it meets: nothing there, the input or the data changing, an animation running, too much to fit, fast repeated actions, cancelling?
4. Does it act where the cause is, in the simplest way the repository allows — a pattern it already uses before a new one?
5. Does it belong to the current step, or will a planned step change it anyway?

Each answer says what backs it: a measurement, a source, documentation, or a reference the user chose for that part of the shell; what is only assumed is said to be assumed. The check is reasoning, not a part of the answer: its findings appear as plain facts beside the idea they concern — what a person will see, which rule it follows, where it breaks — with no heading, label or column that names the check, and the questions that change nothing are left out. When the idea fails, the answer objects to it, whoever proposed it. A proposal about the process itself is checked by questions 2 and 4.

### Layout

```text
lonerism/
├── shell/            — what Quickshell runs: qs -p shell/
│   ├── shell.qml     — only composes: the drawers, background modules, shortcuts
│   ├── modules/      — what is on screen, one directory per module
│   ├── components/   — interface pieces several modules use, and the motion system
│   ├── services/     — QML singletons over Quickshell or the backend: the API of modules and packages
│   ├── utils/        — stateless helpers
│   └── assets/       — shaders with their .qsb, images
├── backend/          — the C++ QML module the services stand on, with its tests
├── default/          — the defaults the shell reads from shellDir/../default: config, themes
├── config/           — examples of the person's own files in ~/.config/lonerism, under config/lonerism/
├── tools/            — the scripts the repository is checked and maintained with
└── build/            — what the build makes, untracked
```

Dependencies run one way: `modules` → `components`, `services`, `utils`; `services` → the backend module, Quickshell; `components` → `services`, `utils`. Nothing imports a module from another module except through `modules/drawers`, and nothing below `modules` imports a module. Only `services` import the backend module.

**Drawers.** `modules/drawers/` is the one surface: one layer window per screen, its shape, its input mask, its exclusive zone, hover, clicks and hot corners. It is the only owner of the surface's state: whether the bar is collapsed or expanded and which popup is open. A module never creates a window of its own; it gives the drawers its `Wrapper.qml`, which places and moves it on the surface, and its `Content.qml`, which draws what is inside. One popup is open at a time. Notifications and the OSD are overlays: a popup neither closes nor moves them.

**Motion.** `components/motion/` holds the whole motion system. `Physics.qml` is the only place motion numbers are written and the only place they are converted. `Spring.qml` and `Inertial.qml` are drivers: they give a value and its velocity over time. `Movement.qml`, `Morph.qml`, `Fade.qml`, `Blur.qml`, `Deform.qml` and `Swell.qml` are effects: they take a driver and change one property of an item. An animation is a driver and effects; nothing animates with a number of its own.

**Backend.** The backend knows nothing about the shell: it reads no shell path, no setting and no environment variable on its own, and receives what it needs through properties from its service. It builds and its tests run without Quickshell. It is organized in directories named for the kind of thing they hold, such as `network/` or `formats/`. A type is named for what it is; a type a service stands on is named `<Name>Backend`. A kind that can have several implementations has one contract its service calls and one type per implementation, named `<Kind><Implementation>`.

**Themes.** A theme is a directory with `manifest.json` (name, version, scheme `light` or `dark`) and its files. The shell's themes are in `default/themes/`, the person's in `~/.config/lonerism/themes/`. `colors.toml` holds the full palette and gives each Material 3 color role a tone of it by name, or a tone with an alpha as `{ tone, alpha }`; `services/Theme` gives the roles as colors, a role Material 3 names `on<Role>` as `on.<role>`, because QML takes a property named `on<Capital>` for a signal handler.

**Packages.** The command palette's packages are the only extension point. A package imports from the shell only `qs.services` and `qs.components`.

A new top-level directory or file is a structure change and starts as a proposal.

## 3. Standard Workflow

Use this sequence for every code change:

1. Restate the requested outcome and identify its boundaries.
2. Inspect the relevant implementation and every affected caller.
3. Reproduce a reported defect when practical. Record the exact trigger, state and observable failure.
4. Identify the cause before proposing a change. Do not use a plausible patch as proof of the cause.
5. Check the idea the change carries, by the questions under Checking Ideas.
6. Propose the implementation and the architecture it takes with the reasons for them, the look in numbers for anything visible, and the planned commits with the subject and files of each. Write it after the user approves and corrects the proposal.
7. Make the smallest complete change that satisfies the request.
8. Run the narrow checks for the changed area, then the broader checks that cover its integrations.
9. Review the final diff for unrelated edits, stale comments, generated-file drift and accidental public contract changes.
10. Report exactly what changed, what ran, what remains unverified and what the user should look at on screen. A report that creates or finishes a branch shows the branches as a tree.

Ask one focused question before implementation when materially different interpretations would produce different behavior or architecture. Do not ask for choices that can be established from the repository or reliable primary documentation.

### Root Cause and Layer Ownership

A defect is fixed in the layer that causes it. A compensation in a layer that only shows the symptom leaves the cause in place, and the next change to the real layer breaks the compensation.

What reaches the screen passes through these layers, each owning its part:

1. **Compositor configuration:** layer rules, blur, `ignore_alpha`, layer animations.
2. **Window:** layer-shell layer, anchors, exclusive zone, input mask, namespace.
3. **Surface:** shape, fill, clipping and geometry drawn in QML or a shader.
4. **Content:** layout, text, icons and state.

Establish which layer produces a defect before editing any of them. When the correction belongs to the user's compositor configuration, state the exact change and ask before making it.

Do not tune a value until a defect disappears when that value is not its cause, and do not tune easing to conceal a discontinuity in geometry or lifecycle.

## 4. Scope and Worktree Safety

- Preserve behavior outside the requested scope.
- Do not perform opportunistic refactoring, cleanup, renaming or formatting.
- Match the code immediately surrounding an edit unless a project formatter or explicit rule says otherwise.
- Do not overwrite, discard, stage or commit unrelated user changes.
- Do not use `git reset --hard`, `git clean`, broad `git checkout` or another destructive shortcut to recover from an error.
- Do not delete or replace user configuration, themes, wallpapers or other personal data.
- The repository is public: nothing personal enters code, comments, documentation, tests or commit messages — no reference to other projects of the maintainer, no paths of a particular machine, no one's real data.
- Do not install packages, change compositor configuration, create branches, push, open a pull request or merge unless the task authorizes that action.

When a task overlaps existing changes, work around them. Stop and request direction only when the requested result cannot be produced without modifying or discarding work whose ownership is unclear.

## 5. Paths, Screens and Dependencies

- No absolute paths. User directories come from the XDG variables with their standard fallbacks; the shell's own files come from `Quickshell.shellDir`.
- `Quickshell.shellDir` is the path the shell was started with and does not resolve symbolic links, so the installed shell is reached through a link to the repository root, never through a link to `shell/`.
- Any number of screens, any resolution and any output scale. Lengths are logical pixels and the compositor applies output scaling; no layout is derived from a reference resolution or from the first screen.
- A missing optional dependency disables only the feature that needs it. The rest of the shell keeps working, and the absence is logged once.
- System state comes from a Quickshell module when one provides it, otherwise from a service over a backend type. An external program is started only when neither can provide the result, and its output is parsed in the backend, not in QML.

## 6. Values and Tokens

- Every length, duration, opacity, color and count that shapes the interface has a name. Literal numbers in QML are limited to structural arithmetic such as `0`, `1` or halving.
- A value is named by its owner: `components/` for values shared across the interface, a module for its own, at the top of the file that uses it.
- Motion numbers are named only in `components/motion/Physics.qml`.
- Two values share a name only when they must change together. Equal numbers are not a reason.
- A value of one unit is not derived from a value of another unit unless the relation is physical and stated where it is written.
- Colors come only from the theme's roles. No color is written, lightened, darkened or introduced at the point of use.
- Icons are Material Symbols Rounded.
- Lengths are rounded to whole logical pixels where they are defined.

### Config

- A config key exists only where it has a concrete result a person can observe. There is no master `enabled` switch for a whole section.
- Prefer many independent keys over a curated preset; every surface the shell draws can be turned off on its own.
- A key name explains itself without reading the code that consumes it.
- A config key and a design token are different things: a proportion the interface is built on stays a token.
- When a name or grouping is illogical or ambiguous, name the problem and ask rather than deciding alone.

## 7. Code Style

Code, identifiers, comments, keys, commit messages and repository documentation are written in English.

Follow `.editorconfig` for the character set, line endings and indentation. Markdown is never wrapped by hand: a paragraph or a list item stays on one line, and the editor wraps it on screen. Comments wrap at 80 columns; `.editorconfig` cannot express that, because it applies one width to a whole file.

### Comments

- A comment is rare: new code carries few of them. Each one states a fact about this code that the code cannot show — a unit, a constraint, a reason that is not obvious, a link to another file — in one or two lines.
- A comment is about the code, not about the discussion that produced it: it does not retell how a cause was found, and it claims nothing that was not measured, tested or read in a source.
- Before a commit every new comment is read against the code again. One that restates its line, retells the investigation or claims something unverified is deleted.

### File Organization and Modularity

- Keep each component or module responsible for one coherent part of the system. Separate state ownership, system integration, data transformation and presentation when they can have stable interfaces between them.
- File length is a warning sign, not an automatic threshold. Do not create fragments or wrapper components merely to reduce a line count.
- When the requested work would give a file another responsibility, stop before implementing that structure. Describe the proposed files, their owners, their interfaces and the code that would move, then ask for approval.
- Prefer extending an existing project boundary over inventing a parallel hierarchy.

### QML and JavaScript

- Use `id: root` for a component root when an ID is needed.
- Declare dependencies with `required property`.
- Use `readonly property` for derived state that callers must not assign.
- Keep mutable state next to its owner and maintain one source of truth.
- Presentation renders state; it does not become a competing state owner.
- Preserve declarative bindings. Before assigning imperatively to a bound property, verify that replacing the binding is intentional.
- Prefer explicit state priority and lifecycle transitions over several booleans that can describe contradictory states.
- Check `Loader`, signal connection, timer and asynchronous callback lifetimes.
- Do not hide type or import errors with loosely typed indirection.

### C++ and Qt

- Keep one public backend responsibility per type, declared in its own header and source file, with its `<Type>.test.cpp` beside them.
- Expose each type to QML with `QML_ELEMENT` or `QML_SINGLETON`; nothing is registered by hand.
- System calls, sockets, polling, command-output parsing and structured file parsing belong in the backend. UI composition and presentation state stay in QML.
- Nothing blocks the thread that draws.
- Validate external input and return explicit errors instead of silently manufacturing fallback data.
- A public property, signal, invokable, enum or model-role change requires a search through all QML and C++ consumers.

### GLSL and Generated QSB Files

- Keep each `.frag` or `.vert` source synchronized with its tracked `.qsb`.
- Keep uniform order and types synchronized with the `ShaderEffect` properties and with the vertex and fragment layouts.
- State the coordinate space of non-obvious geometry.
- Endpoint activation must be visually neutral: an effect at zero progress renders the same silhouette as no effect at all.

### Shell Scripts

- Use Bash with `set -euo pipefail`.
- Quote path and argument expansions.
- Use `mktemp` for temporary directories and remove them with a scoped trap.
- Resolve destructive targets before acting and reject unexpectedly broad paths.

### User Files

- Never write over a file the user may have edited, except to carry out what the person did in the interface; then only the keys that action concerns change. The shell creates a file only when it is missing and only when a feature needs to write it.
- Do not create user directories merely because a default setting mentions them.
- Validate every external file before it replaces the last known good runtime representation; an invalid value is reported and does not take effect.

## 8. Code Markers

Use the narrowest applicable marker. A marker that asks for an action is written in capitals; one that describes a state has only its first letter capital.

- **`#TODO`** — planned work that is not yet done. State what remains to be done.
- **`#FIXME`** — a known defect with a known correction that has not yet been applied.
- **`#Debug`** — temporary debugging or instrumentation code. State why it is present and the condition under which it should be removed.
- **`#Warning`** — non-obvious behavior or a way the surrounding code can be broken by an unwary future change.
- **`#Error`** — a known defect whose cause or correction is not yet understood. State what fails and what has already been ruled out.
- **`#HACK`** — a workaround for behavior that cannot be corrected in the layer that owns it: another program, a library, Quickshell or the compositor. State what is worked around, why it cannot be corrected at its source and when the workaround can be removed.
- **`#REVIEW`** — a place to be reconsidered as a whole later. State what is to be reviewed and by what measure.

Place the target language's comment token before the marker. Do not leave a marker instead of completing an in-scope requirement.

## 9. Debugging Playbooks

The shell is started by path, so every `qs` command takes the shell directory:

```sh
qs log -p <repo>/shell -t 250 --no-color
```

### General Defect

1. Reduce the report to a repeatable trigger and expected/actual result.
2. Trace state from its owner to the rendered or external effect.
3. Add temporary instrumentation only when existing logs cannot answer the question, and remove it before handoff unless explicitly requested.
4. Change one causal variable at a time.
5. Reproduce the original trigger and nearby edge cases after the change.

### State and Lifecycle Failure

1. Identify the state owner before editing a presentation.
2. Record the order of state assignment, loader activation, transition start, content reveal, close and delayed cleanup.
3. Test interruption and reversal, not only a completed forward transition.
4. Verify that stale callbacks cannot mutate the next state.

### Visual, Layer or Animation Failure

1. Walk the layers of section 3 from the compositor down and name the one that produces the defect.
2. Inspect entrance, settled state, exit, reversal and the frame after visual completion.
3. Test hover, click targets and input masks on every screen the surface can appear on.

### Rigs Outside the Shell

1. Load the component file in `qml6` with stubs for the `qs.*` modules it imports. Quickshell's own modules are built into `qs` and cannot be imported there.
2. `QT_QPA_PLATFORM=offscreen` alone uses the software scene graph, which draws no `ShaderEffect`; add `QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl`.
3. Read pixels through `QQuickView::grabWindow()` in a small C++ harness. `grabToImage` returns an empty image offscreen.

### Writes to User Directories

1. Start the shell with `XDG_CONFIG_HOME`, `XDG_STATE_HOME` and `XDG_CACHE_HOME` pointed at a scratch directory, so nothing touches the real configuration.
2. Check what it created, then start it again and confirm that nothing is written twice or over an edited file.

## 10. Recovery When the Working State Is Broken

If a change causes broad or unclear failure:

1. Stop editing. Do not stack speculative fixes.
2. Capture `git status --short`, the relevant diff, build output and runtime log.
3. Separate pre-existing user changes from changes made for the current task.
4. Identify the smallest failing layer: source, generated artifact, build, process or runtime state.
5. Reverse only the agent-owned edit with a targeted patch when reversal is the safest diagnosis. Never reset the whole worktree.
6. Regenerate artifacts from their sources; do not copy an older artifact over a newer source.
7. If safe recovery requires discarding work of uncertain ownership, stop and ask for direction with the exact files and conflict described.

## 11. Validation Matrix

Run the checks that correspond to the changed area. The matrix lists only checks that exist in the repository; a change that adds a tool, a build step or a test suite adds its row in the same commit.

| Changed area | Required checks |
|---|---|
| Motion (`shell/components/motion/`) | `tools/rig.sh Springs`; `tools/rig.sh Inertia`; `tools/rig.sh Deform`; `tools/rig.sh Swell`: the printed numbers match the spring, friction, stretch and growth they come from |
| Backend | `cmake --preset default`; `cmake --build --preset default`; `ctest --preset default` |
| Shader | `tools/build-shaders.sh`; the rebuilt `.qsb` goes in the same commit as its `.frag` |
| Shell script | `bash -n <changed.sh> [...]`; `shellcheck <changed.sh> [...]` |
| Any text change | verify links, paths, examples and generated references |
| Any change | `git diff --check` and a final scoped diff review |

Do not claim a check passed unless it was executed in the current working state. Runtime behavior requires runtime verification. `tools/rig.sh --screen <Name>` shows a rig in a window, such as `Motion` for the motion effects.

## 12. Commits

- Commit finished, checked work without a separate request. The proposal before the code names the planned commits, with the subject and the files of each; a change to that plan is stated before committing.
- Inspect `git diff`, `git diff --cached`, `git status --short` and `git diff --cached --check` before committing.
- Use Conventional Commits with an English imperative subject: `<type>[optional scope]: <description>`, as short and plain as possible.
- Use `fix`, `feat`, `refactor`, `docs`, `test`, `style`, `perf`, `build`, `ci`, `chore` or `revert` according to the primary observable result.
- Keep one complete concern per commit.
- Include generated files in the same commit as the source that generates them.
- Omit AI authorship and co-author trailers unless explicitly requested.
- Do not amend, rebase, squash or otherwise rewrite existing commits without explicit authorization.

A commit describes the net change relative to its parent, not the sequence of edits made in the working tree. Do not mention bugs, regressions, failed attempts or corrections that existed only during uncommitted development.

A commit has a subject and, as a rule, no body. A body is written only when the subject cannot say what changed, and then it is a line or two.

### Branches

The default branch is `master` and stays usable. Create a branch only when the user requests one.

A branch is named `<kind>/<topic>`, or `<kind>/by<agent>-<topic>` when the user wants the agent's name on it. Which of the two is the user's decision for each branch: ask before creating one. Kinds: `feature`, `fix`, `refactor`, `experiment`, `docs`. A topic is a few words in kebab case naming what the change is about, not the files it touches.

- A branch carries one concern.
- A branch starts from `master` unless its work needs code that exists only on another branch; then the proposal names the base and why.
- Work on a branch other than the one in the working tree is done in a `git worktree` in the agent's scratchpad, removed afterwards.
- Merging happens only on request, with a merge commit (`--no-ff`). A branch is not rebased without a request.
- Branches are kept until the user deletes them; the agent never deletes one.
