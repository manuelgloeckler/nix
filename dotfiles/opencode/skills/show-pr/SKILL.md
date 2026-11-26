---
name: show-pr
description: Work through GitHub pull requests with the user in the herdr-nvim sidebar - open a PR in octo.nvim review mode (comments become a pending GitHub review), or put a PR's unresolved review threads at their local lines so you can address them together. Use inside Herdr when the user wants to review a PR, see a PR, or handle review feedback on a PR.
---

# Show PR

Inside Herdr (`HERDR_ENV=1`), from a checkout of the PR's repository:

```bash
herdr-show-code --pr 2234            # review PR 2234 in octo.nvim (no checkout needed); URL works too
herdr-show-code --pr                 # the PR of the current branch
herdr-show-code --pr-comments 2234   # unresolved review threads -> quickfix list at local lines
herdr-show-code --pr-comments        # same, for the current branch's PR
```

## Reviewing someone's PR (`--pr`)

- octo opens a review tab: changed files on the left, old | new diff; `]q` / `[q` move between files.
- The user comments with `<localleader>ca` (on a line or visual selection; localleader is `\`), suggests code with `<localleader>sa`, and saves the comment buffer to add it to the pending review.
- The user submits with `<localleader>vs` (`:Octo review submit`). Never submit, approve or request changes yourself, and never post review comments with `gh` on the user's behalf unless they explicitly ask.
- You can help first: summarise the PR (`gh pr view N`, `gh pr diff N`) and point at risky parts by file and line.

## Handling review feedback (`--pr-comments`)

- Run it in a checkout of the PR branch (otherwise the lines will not match). Outdated threads are marked `(outdated)`.
- Each thread appears in the quickfix list with its author and first comment; the user steps with `]q` / `[q` and can add their own notes with `<leader>ra` (they land in `.code-review.md`, see the `comments` skill).
- Go through the threads with the user: fix what they agree with, then show the result with `herdr-show-code --diff` (see `show-diff`). Do not resolve threads or reply on GitHub unless asked.

If octo reports a missing `read:project` scope, the user must run `gh auth refresh -h github.com -s read:project` once on that machine.
