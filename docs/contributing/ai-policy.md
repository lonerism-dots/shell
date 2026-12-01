# AI Policy

You can use AI tools on Lonerism, as long as you say so. You answer for everything the model writes as if you'd written it yourself.

## Your Part

- On top of reading the whole diff, as [Checks](checks.md) asks of every change, look at the result on screen yourself before every commit. Don't commit anything you don't understand.
- Run the checks for the area you changed. A model telling you it works is not a check.
- When I ask in review how a change works, explain it in your own words. A change you can't explain doesn't get merged.

## What AI Writes

AI writes only what goes into the repository: code, comments, docs, tests and commit messages. Pull request descriptions, issues and replies in review are yours to write. If English isn't easy for you, write in your own language and run it through a translator.

A translator may only change the language. Every point you made stays, and nothing gets added. Once a tool adds, drops or rewrites what you said, the model wrote it. For the same reason, an agent never opens a pull request or an issue.

## Saying So

- If a model wrote any line a commit adds or changes, the commit ends with a `Co-authored-by` trailer with the model's name and the email address its tool uses for it. Finishing the line you're typing doesn't count, but a suggestion of more lines does. The trailer never carries a session ID or a link to a session:

    ```text
    Co-authored-by: <model> <address>
    ```

- A pull request answers the template's question about AI: which tools took part, and what they did.
- A squash merge keeps you as the author. I write the squashed commit's body myself: a `Co-authored-by` trailer for every other person who committed to the branch, and nothing else. Models get no trailer there, since the pull request already says what they did.

## Breaking It

A pull request that hides AI use, or whose description a model wrote, gets closed without review.
