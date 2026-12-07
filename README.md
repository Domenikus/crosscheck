# crosscheck

Claude Code plugin for a two-reviewer development workflow: superpowers designs, implements and reviews every code change, then Codex reviews it a second time, independently, and checks the fixes. The current workflow phase is shown in the status line.

- **Skill `/crosscheck:workflow`**: every coding task runs through superpowers (design, plan, TDD implementation, review, verification), then a Codex review, a UI check and, when the change shows in the browser, a UI review, then a Codex fix check. Twelve phases: Design, Plan, Implement, Superpowers review, Verify, Codex review, Triage, Fix + re-verify, UI check, UI review, Codex fix check, Finish. Codex reviews by the rules of `crosscheck:review` (read-only `codex-companion task`, limited to the task's own changes; pre-existing changes, plans and specs are left out). Every file the task creates, changes or deletes is staged with `git add` (explicit paths only; pre-existing changes stay unstaged, plans and specs stay untracked); no commits or force pushes unless asked. Commit messages, PR texts, code comments and replies never name Claude, Codex or any other AI tool, and never mention AI assistance.
- **Skill `/crosscheck:review`**: strict senior-engineer review of a branch, PR/MR, diff or working tree in any repository. It loads the repository's own rules (`CLAUDE.md`, `AGENTS.md`, guideline folders, project skills, linter configs) for the touched files, reviews by priority (bugs, guideline violations, architecture/maintainability, readability, missing tests) and returns numbered findings with severity, reason, `file:line` and a paste-ready review comment. Read-only. Within the workflow it is the rule set of the Codex review (phase 6); the superpowers review (phase 4) stays as it is.
- **Skill `/crosscheck:pr-comments`**: answers review comments on a pull/merge request on any platform. It finds the platform from the git remote. **Bitbucket requires the claude.ai Atlassian connector** (no tokens or IDE plugins). For GitHub and GitLab nothing beyond `git`, `curl` and `jq` is needed: an MCP server or platform CLI (`gh`, `glab`) is used if it is already there, otherwise the platform's API with a token from an environment variable, `~/.netrc` or the macOS keychain, passed straight into the request without Claude seeing it. It verifies each unresolved comment against the code, drafts replies, and posts them only after approval: as pending/draft review comments where the platform supports it (GitHub pending review, GitLab draft notes, Bitbucket `pending` comments), otherwise only after saying they will be published immediately. Platform details in `skills/pr-comments/references/`. Code changes a comment needs run through `crosscheck:workflow`.
- **Skill `/crosscheck:ui-review`**: UI review of a change in any repository. It derives scenarios from the diff and the Jira story (through the connector): the ticket behavior, regression smoke checks for screens that share changed code, and per-page checks (console errors, failed requests, server error text, untranslated texts, formats, layout). It writes a test plan to `.crosscheck/ui-review/<branch>/` (excluded from git locally), runs it in a browser (headless is fine) and judges pass/fail only from what it saw; unclear results are `blocked`. It runs without a checkpoint and stops only before data changes (one question for all of them; only on a local database), a risky app start or a login. The report ends with test steps for the pull request. A repository's own UI-review skill takes precedence. Within the workflow it is phase 10, decided in phase 9.
- **Skill `/crosscheck:demo`**: shows a change in the running app so you can check it yourself. Claude writes a demo script covering the complete happy path of the new functionality from the Jira story (through the connector), the task or the diff, starts the app as the project memory note or the repository describes (see "Project memory" below), and walks through the steps in a visible browser (Playwright MCP or Claude in Chrome), step by step or all at once. You give the verdict for every step; Claude never marks a step as ok and never fixes code during the demo. Data is changed only on a local database, marked `DEMO_`, and deleted only after asking. `crosscheck:workflow` offers the demo in phase 12 when the change is visible in the UI; a `not ok` is fixed, verified, checked by Codex and shown again.
- **Project memory** (`references/project-memory.md`, shared by the demo and the UI review): how to run a project is kept in one note per project in Claude Code's persistent memory, never in the repository: start command, URL, login method (never credentials), how to check the served code, local or shared database, whether outgoing traffic is caught, browser notes, and for the UI review the read-only database command, locale and formats, error markers, test data and background jobs. Claude offers to save or update it after a start that needed searching or asking. Browser handling is shared too (`references/browser.md`).
- **SessionStart hook** (`scripts/session-start.sh`): on every session start, resume, `/clear` and compaction, tells Claude to use the workflow skill for coding tasks, taking precedence over the general rules of `superpowers:using-superpowers` (which superpowers still injects), and the review, UI-review, PR-comment and demo skills for their requests, and passes the plugin version, which the skill announces when it starts (`🔁 Using crosscheck:workflow v<version>`). Superpowers itself is not modified.
- **PostToolUse hook** (`scripts/post-tool.sh`, on `Skill` and `Bash`): when the skill loads, shows the user `🔁 Using crosscheck:workflow v<version>` and phase 1; during a run, a phase-starting step (a superpowers skill, `crosscheck:ui-review`, a Codex review / fix-check command) shows the user that phase (`▶ crosscheck · Phase <n>/12 <name>`), plus phases passed over. Fixes inside the UI review and the demo show no phase line. Silent outside a crosscheck run.
- **Status line** (`scripts/statusline.sh`): shows `<dir> (<branch>)` and, while the workflow runs, its current phase. It reads the last `▶ crosscheck · Phase …` line (from the hook or from Claude) from the session transcript until a `✔ crosscheck · done` line ends the workflow, so nothing is written to disk and no permission prompts come up.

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

- **Demo and UI review:** a browser tool Claude Code can drive: the Playwright MCP or Claude in Chrome (`/chrome`). The demo needs a visible window (no `--headless`); the UI review also works headless.
- **Jira and Bitbucket:** the claude.ai **Atlassian connector**, connected in claude.ai settings → Connectors with access to Jira and Bitbucket. crosscheck reads Jira tickets and Bitbucket pull requests only through it.

- `superpowers@claude-plugins-official` is declared as a dependency in `plugin.json` and installed with crosscheck; it updates with the official marketplace. If superpowers is also enabled on your claude.ai account, that synced copy does not count as the dependency: run `claude plugin install superpowers@claude-plugins-official` once (the local install then takes precedence over the synced one).
- `codex@openai-codex` is declared as a dependency too. Its marketplace is not built in, so add it before installing crosscheck: `/plugin marketplace add openai/codex-plugin-cc`. Then log in the Codex CLI (`/codex:setup`).
- Plugins cannot set the status line, so add it to `~/.claude/settings.json`, with the path of the installed plugin:

  ```json
  "statusLine": { "type": "command", "command": "<plugin folder>/scripts/statusline.sh", "refreshInterval": 5 }
  ```

## Developing

Working copy: `~/.claude/crosscheck`, added as a folder marketplace, so the installed plugin is read straight from it. Edit, then run `/reload-plugins`.

When a run behaves wrongly, start with [`docs/common-mistakes.md`](docs/common-mistakes.md): known mistakes, where each rule is enforced, problems found in test runs with their fixes, the strings the hook depends on, and how to check a fix. It is not loaded into sessions, so it costs no tokens.
