# Common mistakes and how to fix them

Maintainer reference. This file lives outside `skills/`, so Claude Code never loads it into a session: it costs no tokens. Open it when a crosscheck run behaves wrongly, find the symptom, and fix the place named in "Where it is enforced".

Locations: **W** = `skills/workflow/SKILL.md`, **R** = `skills/review/SKILL.md`, **PC** = `skills/pr-comments/SKILL.md`, **hook** = `scripts/post-tool.sh`, **start** = `scripts/session-start.sh`, **status** = `scripts/statusline.sh`.

## Workflow rules

| Mistake | Correct behavior | Where it is enforced |
|---|---|---|
| Running Codex before tests pass | Phase 5 first; Codex reviews verified code | W, Phases (order) |
| Skipping the superpowers final review because Codex will review anyway | Both run: superpowers (phase 4) first, then Codex (phase 6) | W, Phases: "Two reviews, in order" |
| Handing Codex unfixed superpowers findings | Fix the superpowers findings first so Codex reviews the improved code | W, Phases: "Two reviews, in order" |
| Summarizing Codex output away | Show it verbatim, then triage | W, Codex: "Show the user Codex's output verbatim" |
| Applying every Codex suggestion | Verify each one; dispute with reasons | W, Phase 7 |
| Silently skipping Codex because it isn't installed | Stop and tell the user how to set it up | W, Codex: readiness check |
| Skipping Codex for any reason other than "out of tokens" | Only the token/usage-limit exception allows skipping | W, Codex: "Out of tokens" |
| Skipping Codex for lack of tokens without telling the user | Warn immediately and again in the final report | W, Codex: "Out of tokens" |
| Committing to give Codex a clean branch diff | Use the working-tree scope instead | W, rule 1; Phase 6 scope |
| Running the built-in `codex-companion review` for phase 6 | Read-only `task` with the `crosscheck:review` instructions; the built-in review only as the announced fallback | W, Phase 6 |
| Using `crosscheck:review` for phase 4 | Phase 4 stays `superpowers:requesting-code-review`; `crosscheck:review` is the Codex review's rule set | W, Phases: "Two reviews, in order" |
| Letting a superpowers skill commit per task | Leave changes uncommitted, stage instead | W, rule 1 |
| Subagent prompt without the three required lines (no commit, no `git add` + file list, no self-attribution) | Paste all three lines verbatim into every subagent prompt | W, rule 3 |
| "Co-Authored-By: Claude", "Generated with ..." or a code comment like "added by AI" | Write as the developer; no AI or tool name, no mention of AI assistance | W, rule 6; PC, Reply style; R, Output |
| A new file (test, migration, translation, fixture) left untracked | `git add` it right after the step that created it; check `git status --short` before phases 6 and 10 | W, rule 5 |
| `git add -A` / `git add .` to "catch everything" | Stage the task's paths only; pre-existing changes from the baseline stay unstaged | W, rule 5 |
| Staging the spec or plan (`docs/superpowers/specs/`, `docs/superpowers/plans/`) because `brainstorming` says "committed" | Plans and specs stay untracked unless the user explicitly asks for them in git | W, rule 5 |
| Subagents running `git add` in parallel | Only the controller stages, from the file lists the subagents report | W, rules 3 and 5 |
| Endless review/fix loops | Max two fix-check rounds, then report | W, Phase 9 |
| Declaring findings fixed without the Codex fix check | Phase 9 confirms it; Claude's own claim is not enough | W, Phase 9 |
| Running the fix check with `--write` | Always without `--write`; Codex only checks, Claude fixes | W, Codex: "Never `--write`" |
| Dropping disputed findings from the fix-check prompt | List every Codex finding, fixed or disputed | W, Phase 9 |
| Starting the design without asking about the advisor, or asking without a task-based recommendation | Ask at the start of phase 1 (unless it is already on or the user said not to ask), recommend for design-heavy or risky work, against for small or mechanical changes | W, Advisor |
| Turning the advisor on yourself or editing `advisorModel` in settings | Only the user turns it on with `/advisor <model>`; the skill asks and waits | W, Advisor |
| Long PR replies, e.g. explaining a fix the reviewer asked for | `Fixed.` alone when fixed as suggested; one short sentence only when an explanation is needed; other replies short | PC, Reply style |
| Posting the Jira decisions comment without showing the draft (also after a blanket "approved up front, don't ask"), or editing an older one | Draft in phase 10, post with `addOrEditJiraIssueComment` only after the user's go-ahead for that draft; otherwise report "not posted (no approval)"; a re-run posts a new comment | W, Decision log; rule 7 exception |
| Decisions reconstructed at the end and some missing | Record each user decision as it happens, from phase 1 on | W, Decision log |
| Jira decisions comment names AI tools, the workflow or the advisor, or is not in English | Developer's own note in English; leave out process decisions; say "review" instead of naming the reviewer | W, Decision log; rule 6 |
| Review ignores the Jira story, or flags code that follows a documented decision | Whenever a story key or link is given, read the story, its comments and the `Decisions for <KEY>` comment; unmet acceptance criteria and contradictions are findings, followed decisions are not | R, section 2 |
| Codex review in phase 6 ignores the decisions | Codex cannot read Jira: the phase-6 prompt carries the decision log | W, Phase 6 prompt |
| Reading Jira or Bitbucket through tokens, REST, scripts or IDE plugins | Only through the claude.ai Atlassian connector | W, rule 7; PC, Access; `skills/pr-comments/references/bitbucket.md` |

## Found in test runs

Problems seen in real headless runs, with their cause and the fix that is in place. If one comes back, start here.

| Symptom | Cause | Fix in place |
|---|---|---|
| Superpowers skills not invoked; TDD or review done "by hand" | The model imitates the skill from memory, especially for small tasks | W, Phases: "Invoke the skills, don't imitate them"; phase 3 invokes `test-driven-development` itself, also with subagents |
| Phase lines missing in the chat or status line | The model skips its own banner text when the next step is a tool call | hook shows the announce line and every recognizable phase (systemMessage); W only asks Claude for the rest |
| Phases 2 and 3 shown twice | The transcript is written with a delay, so quick or parallel tool calls (e.g. TDD + subagent-driven-development from one response) cannot see each other's hook messages there | hook keeps the last shown phase per session in `$TMPDIR/crosscheck-hook/<session>.phase`, guarded by a `mkdir` lock |
| Phase 6 missing although Codex ran | Earlier fix counted tool calls in the transcript as "shown"; the Codex command runs in the background and its hook had not fired yet | only real hook messages, Claude's banners and the state file count as shown; a missing 6 is filled in without "skipped" when Codex ran; late hook calls never step back (except 8 after 9) |
| Phase 2 shown twice (Claude + hook) | Claude printed `Phase 2 · condensed` and the hook filled it in too | hook alone fills in a condensed phase 2; W tells Claude not to print it |
| Phases 7–10 missing when Codex found nothing | No skill or Codex call happens in those phases | hook shows phase 10 (and 7–9 as skipped) at the final `git diff --cached --stat` after the Codex review |
| Permission prompts or denials when the phase is written to a file | Claude Code treats files under `~/.claude/` as sensitive | status reads phase lines from the transcript; never write state files (W, Phase display) |
| Phase 9 shown as phase 6 | The fix-check prompt itself contains the word "review" | prompts start with `crosscheck phase 6` / `crosscheck phase 9`; hook checks 9 first |
| `codex: not found` / Codex "not ready" in IDE sessions | IDE-launched sessions lack `/opt/homebrew/bin` on `PATH` | W, Codex setup block exports the usual Codex locations in every command |
| `unexpected EOF while looking for matching '` | A here-doc inside `$(...)` breaks in macOS's bash 3.2 when the text contains an apostrophe | comment bodies go through a temp file (`skills/pr-comments/references/*.md`) |
| Bitbucket comments without line, reply parent or resolved state | The Atlassian connector drops these fields unless asked, even with `view: "full"` | `references/bitbucket.md` lists the explicit `responseFields` |
| crosscheck fails to load: dependency "superpowers" not installed | A claude.ai-synced superpowers copy does not satisfy a marketplace dependency and blocks the auto-install | install `superpowers@claude-plugins-official` explicitly, or set `"syncClaudeAiPlugins": false` |

## Do not break

The hook and the status line find their way by these exact strings. Change them only together with `scripts/post-tool.sh` and `scripts/statusline.sh`:

- `▶ crosscheck · Phase <n>/10 <name>` (phase lines)
- `✔ crosscheck · done` (ends a run)
- `🔁 Using crosscheck:workflow v<version>` (announce line)
- `crosscheck phase 6` / `crosscheck phase 9` (first line of the Codex prompts)
- `crosscheck hook: the user has been shown` (hook note to Claude)
- `crosscheck version:` (SessionStart context line)
- `git diff --cached --stat` (the phase-10 staging check in the skill: the hook shows phase 10 when it sees this command after the Codex review)

The hook's state file `$TMPDIR/crosscheck-hook/<session id>.phase` (last phase shown, `mkdir` lock beside it) is what prevents duplicate phase lines; the transcript alone is written too late for that.

## Checking a fix

- **Hook:** pipe a fake PostToolUse input into `scripts/post-tool.sh` with a small transcript (`jq -cn` lines of `assistant` tool_use/text entries and `attachment` entries of type `hook_system_message`), and compare the `systemMessage`.
- **Whole workflow:** in an empty temp git repo with a `CLAUDE.md` rule and an unrelated uncommitted change, run a headless session and read its stream:

  ```bash
  claude -p "<small coding task>. This is a small task: condense design and plan. I approve the obvious design up front, do not ask me questions, choose sensible defaults and run the whole workflow to the end without waiting for me." \
    --max-turns 150 --output-format stream-json --verbose --include-hook-events \
    --allowedTools "Bash,Read,Edit,Write,Glob,Grep,Skill,Agent,TodoWrite,TaskCreate,TaskUpdate,TaskList" > run.log
  ```

  Check: phase lines 1–10 in order (hook `hook_system_message` attachments in the session transcript plus Claude's text), the skills invoked, the three required lines in every subagent prompt, the Codex prompt marker and scope, `git status --short` (only task files staged, nothing committed), and no AI names in the changed files. One run costs about 1–1.50 $.
