# dominik-claude-plugin

Private Claude Code marketplace `dominik-local` with one plugin, `dominik`: a development workflow where superpowers designs, implements and reviews a change and Codex adds a second independent review and a fix check, plus a status line that shows the current workflow phase. Details: [dominik/README.md](dominik/README.md).

## Install

At the prompt of a Claude Code terminal session:

```
/plugin install dominik --marketplace Domenikus/dominik-claude-plugin
```

From a shell:

```
claude plugin install dominik --marketplace Domenikus/dominik-claude-plugin
```

Answer `y` to add the marketplace, then pick the user scope.

This repository is private: installing needs read access on GitHub and a git credential for github.com on the machine (an SSH key, or `gh auth login` then `gh auth setup-git`).

## Requirements and setup

- Plugins `superpowers@claude-plugins-official` and `codex@openai-codex`, with the Codex CLI logged in (`/codex:setup`).
- The status line is not part of the plugin (plugins cannot set it). Add to `~/.claude/settings.json`, with the path of the installed plugin:

  ```json
  "statusLine": { "type": "command", "command": "<plugin folder>/scripts/statusline.sh", "refreshInterval": 5 }
  ```
