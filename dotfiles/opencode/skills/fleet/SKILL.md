---
name: fleet
description: "List every coding-agent session across all Herdr machines (harness, status, folder, title, PR). Only when the user explicitly invokes /fleet or asks for this skill by name; never load it on your own."
disable-model-invocation: true
---

# Fleet

Show the user every agent session Herdr knows about, on this machine and on each saved Herdr machine.

1. Run `herdr-fleet` (in `~/.local/bin`). It prints one tab-separated line per agent:
   machine, pane, harness[/name], status (working, idle, done, blocked), folder, title, PR.
   A machine that does not answer prints `unreachable: <reason>`; report it, do not retry in a loop.
2. Summarise for the user, grouped by machine: what is working, what is blocked or done and waiting for them, and anything related to the current task (same repo or PR). Keep it short; show the table only if asked.
3. Only the Mac has the other machines saved. On a remote, the list covers that machine alone; say so.

To look closer at one agent, follow the `herdr` skill with the same machine prefix:
`herdr --machine <machine> agent read <pane>`. Do not prompt, send keys to, or stop another agent unless the user asks.
