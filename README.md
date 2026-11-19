# crosscheck

Claude Code plugin for a two-reviewer development workflow: superpowers designs, implements and reviews every code change, then Codex reviews it a second time, independently, and checks the fixes. The current workflow phase is shown in the status line.

- **Skill `/crosscheck:workflow`**: every coding task runs through superpowers (design, plan, TDD implementation, review, verification), then a Codex review and a Codex fix check. Every file the task creates, changes or deletes is staged with `git add` (explicit paths only; pre-existing changes stay unstaged); no commits or force pushes unless asked.
- **SessionStart hook** (`scripts/session-start.sh`): on every session start, resume, `/clear` and compaction, tells Claude to use the skill for coding tasks (taking precedence over the general rules of `superpowers:using-superpowers`, which superpowers still injects) and passes the plugin version, which the skill announces when it starts (`🔁 Using crosscheck:workflow v<version>`). Superpowers itself is not modified.
- **PostToolUse hook** (`scripts/post-tool.sh`, on `Skill` and `Bash`): when the skill loads, shows the user `🔁 Using crosscheck:workflow v<version>`; during a run, a phase-starting step (a superpowers skill, a Codex review / fix-check command) reminds Claude to print that phase's banner. Silent outside a crosscheck run.
- **Status line** (`scripts/statusline.sh`): shows `<dir> (<branch>)` and, while the workflow runs, its current phase. It reads the last `▶ crosscheck · Phase …` banner from the session transcript until a `✔ crosscheck · done` line ends the workflow, so nothing is written to disk and no permission prompts come up.

## Install

At the prompt of a Claude Code terminal session (the first line adds the marketplace of the Codex dependency):

```
/plugin marketplace add openai/codex-plugin-cc
/plugin install crosscheck --marketplace Domenikus/crosscheck
```

From a shell:

```
claude plugin marketplace add openai/codex-plugin-cc
claude plugin install crosscheck --marketplace Domenikus/crosscheck
```

Answer `y` to add the marketplace, then pick the user scope.

This repository is private: installing needs read access on GitHub and a git credential for github.com on the machine (an SSH key, or `gh auth login` then `gh auth setup-git`).

## Requirements and setup

- `superpowers@claude-plugins-official` is declared as a dependency in `plugin.json` and installed with crosscheck; it updates with the official marketplace. If superpowers is also enabled on your claude.ai account, that synced copy does not count as the dependency: run `claude plugin install superpowers@claude-plugins-official` once (the local install then takes precedence over the synced one).
- `codex@openai-codex` is declared as a dependency too. Its marketplace is not built in, so add it before installing crosscheck: `/plugin marketplace add openai/codex-plugin-cc`. Then log in the Codex CLI (`/codex:setup`).
- Plugins cannot set the status line, so add it to `~/.claude/settings.json`, with the path of the installed plugin:

  ```json
  "statusLine": { "type": "command", "command": "<plugin folder>/scripts/statusline.sh", "refreshInterval": 5 }
  ```

## Developing

Working copy: `~/.claude/crosscheck`, added as a folder marketplace, so the installed plugin is read straight from it. Edit, then run `/reload-plugins`.
