# crosscheck

Claude Code plugin for Dominik's development workflow: superpowers designs, implements and reviews every code change, then Codex reviews it a second time, independently, and checks the fixes. The current workflow phase is shown in the status line.

- **Skill `/crosscheck:workflow`**: every coding task runs through superpowers (design, plan, TDD implementation, review, verification), then a Codex review and a Codex fix check. No commits or force pushes unless asked.
- **SessionStart hook** (`scripts/session-start.sh`): tells Claude to use the skill for coding tasks, passes the session id for phase tracking, and removes the superpowers plugin's own SessionStart injection whenever a superpowers update restores it (original kept as `hooks.json.orig`).
- **Status line** (`scripts/statusline.sh`): shows `<dir> (<branch>)` and, while the workflow runs, its current phase, read from `~/.claude/state/crosscheck/phase-<session id>`.

## Install

At the prompt of a Claude Code terminal session:

```
/plugin install crosscheck --marketplace Domenikus/crosscheck
```

From a shell:

```
claude plugin install crosscheck --marketplace Domenikus/crosscheck
```

Answer `y` to add the marketplace, then pick the user scope.

This repository is private: installing needs read access on GitHub and a git credential for github.com on the machine (an SSH key, or `gh auth login` then `gh auth setup-git`).

## Requirements and setup

- Plugins `superpowers@claude-plugins-official` and `codex@openai-codex`, with the Codex CLI logged in (`/codex:setup`).
- Plugins cannot set the status line, so add it to `~/.claude/settings.json`, with the path of the installed plugin:

  ```json
  "statusLine": { "type": "command", "command": "<plugin folder>/scripts/statusline.sh", "refreshInterval": 5 }
  ```

## Developing

Working copy: `~/.claude/crosscheck`, added as a folder marketplace, so the installed plugin is read straight from it. Edit, then run `/reload-plugins`.
