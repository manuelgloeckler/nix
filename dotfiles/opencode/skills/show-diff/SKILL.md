---
name: show-diff
description: Show the user a git diff in the herdr-nvim sidebar (each changed hunk in the quickfix list, or side by side with diffview) so they can review your changes and leave comments you then apply. Use inside Herdr when you finish a change and want it reviewed, before committing or opening a PR, or when the user asks to see the current changes or a branch diff.
---

# Show diff

Inside Herdr (`HERDR_ENV=1`):

```bash
herdr-show-code --diff                       # uncommitted changes, new untracked files included
herdr-show-code --diff main...HEAD           # this branch against main (any git revision works)
herdr-show-code --diff -- src/ tests/        # only these paths
herdr-show-code --side-by-side [REV]         # diffview.nvim: file list plus old | new panes
```

- `--diff` puts every changed hunk in the quickfix list and selects the first. The user steps with `]q` / `[q`; gitsigns marks changed lines, and `<leader>ghp` previews the old text of a hunk.
- `--side-by-side` is for reading, not commenting; the sidebar is narrow, so mention `prefix+z` (zoom) and `<leader>gD` (close).
- Prefer `--diff` with paths over a huge diff: skip lock files and generated code unless they matter.
- Say in one line what the diff contains and what you want looked at; do not type into the sidebar.

## Review comments

- The user selects lines in a hunk (or keeps the selection) and presses `<leader>ra` to comment (`<leader>rt` templates, `<leader>rl` list).
- Comments land in `.code-review.md` in the sidebar's working directory (normally the repo root).
- When the user says they are done, apply `.code-review.md` as the `comments` skill describes (it deletes the file afterwards), then offer to show the new diff.

For specific places rather than changes, use the `show-code` skill (`herdr-show-code PATH:LINE-END ...`).
