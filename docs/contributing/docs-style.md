# Docs Style

This page is for you if you write or edit Lonerism's documentation.

## Who Reads What

The docs are in English, with American spelling.

- `docs/` is for the user, one page per task, like installing or writing a theme.
- `docs/contributing.md` is for anyone who changes Lonerism. It walks through how a change gets in and links to the pages in `docs/contributing/`.

User pages never link to the contributor pages. Someone who just wants to run the shell shouldn't end up reading about releases. Contributor pages link to user pages whenever they need to.

The docs don't retell how the code works inside. That's what the code is for, and a retelling goes stale with the next commit. They don't retell a command's `--help` either. A page gives the command a task needs, and the command's own usage lists the rest.

A page says what's true now. It never says how a rule or a behavior used to differ, and never denies what the reader has no reason to expect.

## Voice

Write the way you'd explain it to a person sitting next to you: plainly, directly, and with an opinion. If something is a bad idea, say so.

- The reader is "you". In the contributor pages, a person who uses Lonerism is "the user".
- Write Lonerism in prose and headings, and `lonerism` in paths, commands and code.
- Keep sentences short, one statement each.
- When the reason for a rule isn't obvious, give it right next to the rule. When it is obvious, don't.
- Jokes and exclamation marks are fine. So is "please".
- "I" is the maintainer. While there's only one, write "I", never "we": "I merge it", not "we merge it".
- Advice from the maintainer says whose it is: "I recommend...".
- A rule reads as a rule. No "consider" or "try to": if it's written here, it applies.
- Bold or italics mark the one word that matters on a user page or in a warning. Don't use them to make one rule look stricter than the rest.
- A section only some readers need can have a question for a heading, like "No display?".
- Show directory layouts as trees and comparisons as tables.
- Write a how-to as a heading named after the task, like "Making a Release", followed by numbered steps.
- Put each rule in the section about the part it governs, and nowhere else.

## Markdown

- Keep each paragraph and list item on one line. Don't wrap lines by hand.
- Put a warning at the top of its section, as `> [!WARNING]`, so it's read before what it warns about. Use `> [!NOTE]`, `> [!TIP]` and `> [!IMPORTANT]` where they help.
- Indent code in an example the way `.editorconfig` indents files of that language.
- Link a page or section with a relative link the first time a section mentions it.
- Write the repository's files and directories as code, with the path from the repository root when the name alone is ambiguous. Don't link them.
- External links point to the primary source.
- Use a numbered list for steps done in order. Keep commands that serve one purpose in one block, and start a new block when the purpose changes.
- Every command and example works in the repository as it is.

## Config Keys

`docs/configuration.md` describes every key for the user. Each TOML table, like `[bar]`, gets its own heading and a Markdown table of its keys. A subtable, like `[section.subsection]`, gets a heading one level lower and a table of its own.

```markdown
### Bar

| Name | Description | Type | Default | Limits |
|---|---|---|---|---|
| workspacesShown | How many workspaces the bar shows at once, paging to the active one, or `0` to hide them | int | `5` | [0 - 20] |
| workspacesTotal | The highest workspace number the bar shows, or `0` for no limit, though an active workspace past it still shows | int | `10` | [0 - ...] |
```

- List keys by their short name, in the order of `default/lonerism/config.toml`.
- Start a description with a capital letter and end it without a period.
- If a key takes a fixed set of values, list them in its description. If there are more than four, list them below the table.
- Anything that doesn't fit in a row goes below the table, under the key's name in bold, and the row points to it.
- Write defaults as code.
- Write limits as `[min - max]`, with `...` for a missing bound. Leave out the `Limits` column when no key in the table has limits.
- Document a key in the same commit that adds it to `default/lonerism/config.toml`.
