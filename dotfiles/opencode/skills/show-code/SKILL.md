---
name: show-code
description: Show the user specific code in the herdr-nvim sidebar (file and line range selected, several places as a quickfix list) so they can read it and leave review comments you then apply. Use inside Herdr when you want the user to look at code you changed or found, when they ask to see or review code, or when you need their decision on a specific passage.
---

# Show code

Inside Herdr (`HERDR_ENV=1`) point the user at code instead of pasting it:

```bash
herdr-show-code src/model.py:120-158                      # one range, selected
herdr-show-code src/model.py:120-158 tests/test_model.py:40 # several: quickfix list
```

- `PATH[:LINE[-END]]`; paths are relative to your working directory.
- The first location opens in this tab's herdr-nvim sidebar (created if needed); a range is shown as a visual selection.
- With several locations the quickfix list holds them all: `]q` / `[q` step through them.
- Do not steal focus or type into the sidebar yourself. Say which locations you opened and why, in one line each.

## Review comments

Tell the user how to comment, then wait for them:

- Select lines (or keep the shown selection) and press `<leader>ra` to add a comment; `<leader>rt` picks a template, `<leader>rl` lists comments.
- Comments are saved to `.code-review.md` in the sidebar's working directory (your folder, normally the repo root).

When the user says they are done, read `.code-review.md` and apply it exactly as the `comments` skill describes (it deletes the file afterwards).

For changes (uncommitted work, a branch against main), use the `show-diff` skill (`herdr-show-code --diff`).

Requirements: the herdr-nvim plugin and `nvim`; hosts synced with `dotsync` link the helper to `~/.local/bin/herdr-show-code`.
