# Contributing

So you want to change something in Lonerism? I'm the only maintainer, so every pull request ends up with me. This page follows a change from your first idea to a commit on `master`.

The rest lives in `docs/contributing/`:

- [Building](contributing/building.md) - getting the shell built and running from your clone
- [Checks](contributing/checks.md) - what to run for the part you changed
- [Architecture](contributing/architecture.md) - where everything lives and what may depend on what
- [Code Style](contributing/code-style.md) - how the code is written
- [Docs Style](contributing/docs-style.md) - how these pages are written
- [AI Policy](contributing/ai-policy.md) - working with AI tools, and saying so
- [Releasing](contributing/releasing.md) - releases and patches, for the maintainer

## No Exceptions

Every rule in these pages applies as written, with no exception for a single case. A change that needs one doesn't go in. If a rule doesn't fit a real case, change the rule first, in a separate change that covers every case. The code comes after that.

## Before You Start

Got a fix or a small change? Send a pull request right away.

Something new, like a module, a directory, a plugin type or a public contract, starts as an issue from the Idea form. I'd rather agree on the design with you before you write it than ask for a rewrite in review. Besides what the form asks, tell me:

- what the user gets from it
- what it takes from the system: a Quickshell module, a plugin type or an external program
- which config keys it adds

By a public contract I mean anything another part of the shell or a user's file relies on: a property, signal or function another module calls, a config key, or a file format like the theme files.

## Commits

Commit subjects and pull request titles follow [Conventional Commits](https://www.conventionalcommits.org/):

```text
<type>[(<scope>[,<scope>])][!]: <description>
```

- The subject is English, in the imperative: "add", not "added". Keep it short and plain.
- The type, from `types.txt` in the organization’s `.github` repository, names what someone will notice first. A `!` before the colon means the change breaks something the user or another part of the shell relies on.
- A generated file, like a shader's `.qsb`, goes in the same commit as its source.
- The message says what changes. How you got there, and bugs that never made it to `master`, stay out of it.
- The subject is usually all a commit needs. Write a line or two of body only when the subject can't say what changed.
- A commit written with an AI tool follows the [AI Policy](contributing/ai-policy.md).

### Scopes

A scope says which part of Lonerism the change is for. It's optional, and it comes from `.github/scopes.txt`. A change for two parts names both, with a comma: `fix(bar,surface): ...`. A change across the whole shell, like a global rename, has none.

A new part brings its scope along. The pull request that adds an on-screen display (OSD) also adds `osd` to `.github/scopes.txt`, so its own title can already be `feat(osd): add the OSD`.

## Branches

| Kind | Starts from | Ends up |
|---|---|---|
| `feature`, `fix`, `refactor`, `docs` | `master` | in `master`, through a pull request |
| `release` | the last release's tag | in a tag, see [Releasing](contributing/releasing.md) |
| `experiment` | `master` | nowhere: no pull request, never in `master` |

A branch is named `<kind>[(<scope>)]/<topic>`: the kind, a scope if one fits, then a few words in kebab case. A release branch is `release/vX.Y.Z`. Your shell treats the parentheses as syntax, so quote the name:

```sh
git switch -c 'fix(bar)/clock-seconds'
```

Push a branch that's headed for `master` together with its pull request, which can be a draft. If an experiment works out, rename it to a kind that has a pull request:

```sh
git branch -m 'experiment(bar)/media' 'feature(bar)/media'
git push -u origin 'feature(bar)/media'
git push origin --delete 'experiment(bar)/media'
```

Branches in your fork can have any name you like.

## How master Changes

`master` has a linear history. Changes land in it one of two ways:

- commits pushed straight to `master`, one or a few at a time
- a bigger piece of work on one topic, through a pull request that gets squashed into one commit

Without push access, it's always a pull request.

## Pull Requests

- One pull request, one change. An unrelated fix gets a pull request of its own.
- The title becomes the subject of the squashed commit, so it follows [Commits](#commits). The commits on your branch are yours: only the squashed one reaches `master`, so they don't have to build or follow the format.
- In the description, answer the template's questions.
- Keep your branch up to date however you like.
- Once the checks pass, I merge it as one commit, titled with the pull request's title and `(#<number>)`.

Working from a fork:

```sh
git clone https://github.com/<you>/shell
cd shell
git remote add upstream https://github.com/lonerism-dots/shell
git fetch upstream
git switch -c '<kind>/<topic>' upstream/master
```

## Reverting

A revert is a commit of its own: `revert: <the subject of the reverted commit>`. GitHub's Revert button titles its pull request `Revert "..."`, which the Check pull request workflow rejects, so rename it before merging.

## What Stays Out

The repository is public, so it must not contain paths from your machine, references to unrelated projects, or anyone's real personal data.
