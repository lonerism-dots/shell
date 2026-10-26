# Lonerism

The project's rules are in CONTRIBUTING.md and apply in full:

@CONTRIBUTING.md

This file adds how an agent works with this code.

## Before Changing Code

- The current implementation is the source of truth for project behavior. Names and comments are context, not proof of what code does: inspect definitions, callers and runtime wiring before changing them.
- A new module, directory, backend type, public contract, file format or top-level file, and a change that gives a file another responsibility, is agreed with the maintainer before it is written.
- When a config key's name or grouping is illogical or ambiguous, name the problem and ask rather than deciding alone.

## Defects

- Establish which layer of CONTRIBUTING.md §6 produces a defect before editing any of them. When the correction belongs to the user's compositor configuration, state the exact change and ask before making it.
- A change that suppresses the event setting a defect off — a repeated signal, one particular input — leaves the defect for the next trigger.
- Do not tune a value until a defect disappears when that value is not its cause, and do not tune easing to hide a discontinuity in geometry or lifecycle.

### General Defect

1. Reduce the report to a repeatable trigger and expected/actual result.
2. Trace state from its owner to the rendered or external effect.
3. Add temporary instrumentation only when existing logs cannot answer the question, and remove it before handoff unless asked to keep it.
4. Change one causal variable at a time.
5. Reproduce the original trigger and nearby edge cases after the change.

### State and Lifecycle Failure

1. Identify the state owner before editing a presentation.
2. Record the order of state assignment, loader activation, transition start, content reveal, close and delayed cleanup.
3. Test interruption and reversal, not only a completed forward transition.
4. Verify that stale callbacks cannot mutate the next state.

### Visual, Layer or Animation Failure

1. Walk the layers from the compositor down and name the one that produces the defect.
2. Inspect entrance, settled state, exit, reversal and the frame after visual completion.
3. Test hover, click targets and input masks on every screen the surface can appear on.

### Rigs Outside the Shell

1. Load the component file in `qml6` with stubs for the `qs.*` modules it imports. Quickshell's own modules are built into `qs` and cannot be imported there.
2. `QT_QPA_PLATFORM=offscreen` alone uses the software scene graph, which draws no `ShaderEffect`; add `QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl`.
3. Read pixels through `QQuickView::grabWindow()` in a small C++ harness. `grabToImage` returns an empty image offscreen.

### Writes to User Directories

1. Start the shell with `XDG_CONFIG_HOME`, `XDG_STATE_HOME` and `XDG_CACHE_HOME` pointed at a scratch directory.
2. Check what it created, then start it again and confirm that nothing is written twice or over an edited file.

## Comments and Markers

- No file has a header that retells what it does, and no comment restates the line or the block beside it: QML says that itself.
- Before a commit, read every new comment against the code again. One that restates its line, retells the investigation or claims something unverified is deleted.
- Before writing a marker other than `#Warning`, say what will remove it: the work a `#TODO` waits for, the correction a `#FIXME` names, the condition that ends a `#Debug` or a `#HACK`.
- Give a marker a topic only when someone will search for it: name the change that will look for these places and the word it will be searched by. One cause has one topic; search for an existing topic before making a new one. A topic a reader would not understand is worse than none.
- Do not leave a marker instead of completing an in-scope requirement.

## Checks

Do not claim a check passed unless it ran in the current working state. Runtime behavior needs runtime verification.

## Commits and Branches

- Omit AI authorship and co-author trailers unless explicitly requested.
- A branch that carries an agent's name is named `<kind>/by<agent>-<topic>`.
