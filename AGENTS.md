# Lonerism

The project's rules live in these pages, and every one of them applies to you in full:

@docs/contributing.md
@docs/contributing/building.md
@docs/contributing/checks.md
@docs/contributing/architecture.md
@docs/contributing/code-style.md
@docs/contributing/docs-style.md
@docs/contributing/ai-policy.md
@docs/contributing/releasing.md

Where your tool's defaults say otherwise, these pages win. That goes for commit trailers too: follow the AI Policy, not your tool's own attribution.

The rest of this file is about how an agent works with this code.

What the code does right now is the truth about the project. Names and comments tell you where to look, not what's there. Read the definitions, the callers and the runtime wiring before you change anything.

## Defects

- Before you edit anything, find out which layer produces the defect. The Layers section of `docs/contributing/architecture.md` lists them.
- Silencing the event that sets a defect off, like a repeated signal or one particular input, leaves the defect waiting for the next trigger.
- Don't nudge a value that isn't the cause until the defect disappears, and don't retune a spring to hide a jump in geometry or lifecycle.

### State and Lifecycle Failure

1. Find the state's owner before you edit how it's presented.
2. Write down the order of state assignment, loader activation, transition start, content reveal, close and delayed cleanup.
3. Test interrupting and reversing, not only a forward transition that runs to the end.
4. Make sure a stale callback can't change the next state.

### Visual, Layer or Animation Failure

1. Look at the entrance, the settled state, the exit, the reversal, and the first frame after the animation ends.
2. Test hover, click targets and input masks on every screen the surface can show up on.
