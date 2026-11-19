# dominik

Dominik's personal Claude Code plugin, installed from the local marketplace `dominik-local` (`~/.claude/local-plugins`).

- **Skill `dominik:dev-workflow`**: every coding task runs through superpowers (design, plan, TDD implementation, review, verification), then a Codex review and a Codex fix check. No commits or force pushes unless asked.
- **SessionStart hook** (`scripts/session-start.sh`): tells Claude to use the skill for coding tasks, passes the session id for phase tracking, and removes the superpowers plugin's own SessionStart injection whenever a superpowers update restores it (original kept as `hooks.json.orig`).
- **Status line** (`scripts/statusline.sh`): shows `<dir> (<branch>)` and, while the workflow runs, its current phase. Plugins cannot set the status line themselves, so `~/.claude/settings.json` points `statusLine` at this script.

Edits take effect after `/reload-plugins` (the plugin is read from this folder, not from a copy).
