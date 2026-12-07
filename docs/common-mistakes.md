# Common mistakes and how to fix them

Maintainer reference. This file lives outside `skills/`, so Claude Code never loads it into a session: it costs no tokens. Open it when a crosscheck run behaves wrongly, find the symptom, and fix the place named in "Where it is enforced".

Locations: **W** = `skills/workflow/SKILL.md`, **R** = `skills/review/SKILL.md`, **PC** = `skills/pr-comments/SKILL.md`, **D** = `skills/demo/SKILL.md`, **UI** = `skills/ui-review/SKILL.md` (with `references/pitfalls.md`, `references/test-plan-template.md`), **shared** = plugin-level `references/browser.md` and `references/project-memory.md`, **hook** = `scripts/post-tool.sh`, **start** = `scripts/session-start.sh`, **status** = `scripts/statusline.sh`.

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
| Endless review/fix loops | Max two fix-check rounds, then report | W, Phase 11 |
| Declaring findings fixed without the Codex fix check | Phase 11 confirms it; Claude's own claim is not enough | W, Phase 11 |
| Running the fix check with `--write` | Always without `--write`; Codex only checks, Claude fixes | W, Codex: "Never `--write`" |
| Dropping disputed findings from the fix-check prompt | List every Codex finding, fixed or disputed | W, Phase 11 |
| Starting the design without asking about the advisor, or asking without a task-based recommendation | Ask at the start of phase 1 (unless it is already on or the user said not to ask), recommend for design-heavy or risky work, against for small or mechanical changes | W, Advisor |
| Turning the advisor on yourself or editing `advisorModel` in settings | Only the user turns it on with `/advisor <model>`; the skill asks and waits | W, Advisor |
| Long PR replies, e.g. explaining a fix the reviewer asked for | `Fixed.` alone when fixed as suggested; one short sentence only when an explanation is needed; other replies short | PC, Reply style |
| Posting the Jira decisions comment without showing the draft (also after a blanket "approved up front, don't ask"), or editing an older one | Draft in phase 12, post with `addOrEditJiraIssueComment` only after the user's go-ahead for that draft; otherwise report "not posted (no approval)"; a re-run posts a new comment | W, Decision log; rule 7 exception |
| Decisions reconstructed at the end and some missing | Record each user decision as it happens, from phase 1 on | W, Decision log |
| Jira decisions comment names AI tools, the workflow or the advisor, or is not in English | Developer's own note in English; leave out process decisions; say "review" instead of naming the reviewer | W, Decision log; rule 6 |
| Review ignores the Jira story, or flags code that follows a documented decision | Whenever a story key or link is given, read the story, its comments and the `Decisions for <KEY>` comment; unmet acceptance criteria and contradictions are findings, followed decisions are not | R, section 2 |
| Codex review in phase 6 ignores the decisions | Codex cannot read Jira: the phase-6 prompt carries the decision log | W, Phase 6 prompt |
| Demo: Claude marks a step ok, or ends with "everything works" | Only the user's answer is a verdict; the `→` line reports what is on screen without judging it | D, Ground rules; D, Steps |
| Demo: clicking on before the verdict in step-by-step pace | End the message after each step and wait; "let me look" means do nothing | D, Steps |
| Demo: starting without the script or the pace question | Show the script with the pace question (step by step / all at once), start only after the go | D, Demo script |
| Demo: asking for verdicts between steps in all-at-once pace | Leave out `Your verdict?`, ask for all verdicts after the last step; still stop at login, error pages and unexpected dialogs | D, Steps |
| Demo shows only part of the new functionality (a fixed number of steps) | The whole happy path of every new or changed feature; error messages and edge cases only when the story asks, others offered as optional steps | D, Demo script |
| Demo: working out or asking how to start the app again in every session | Use the saved run note from the persistent memory; after a start that needed searching or asking, offer in the summary to save one (memory only, never the repository, never credentials); an outdated note is reported and updated, not followed blindly | shared project-memory.md |
| Demo steps written from the code, so the demo can only confirm it | Steps from the story's acceptance criteria or the task; from the diff only when nothing else exists, and say so | D, Demo script |
| Demo runs a start command that migrates, reseeds, rebuilds or touches a shared environment | Ask first; data changes only on a local database, marked `DEMO_` | D, Start the app; D, Ground rules |
| Demo in an invisible (headless) browser, or Claude closing the user's browser | Visible window required, otherwise manual steps; never close a browser Claude did not open | D, Browser; shared browser.md |
| `✔ crosscheck · done` printed before the demo, or phase lines printed for demo fixes | Done marker after the demo and its fixes; demo fixes stay in phase 12 (the hook never steps back) | W, Phase display; W, Phase 10 |
| UI review run for a backend-only, test or docs change, or skipped although the change shows in the browser | Phase 9 decides only by what the change touches; an app that cannot start or a missing browser lead to the UI review's plan-only mode (manual steps in the report) | W, Phases 9 and 10 |
| Phase 9 shown without the decision, or 10 skipped without a reason | Claude skips its own phase text before a tool call (seen in test runs), so phase 9 is recorded with `echo "crosscheck phase 9: <yes|no>: <reason>"`, which the hook shows | W, Phase 9; hook |
| Phase lines printed for fixes during the UI review or the demo | Fixes stay inside phase 10 / 12; the hook never steps back (except 8 after 11) | W, Phase display; hook |
| Codex fix check does not cover UI-review fixes | The phase-11 prompt has a third list for problems found in the UI review | W, Phase 11 |
| UI review marks a scenario `pass` without having seen it, or counts `blocked` as pass/fail | Pass only with browser evidence; unclear → `blocked` | UI, Ground rules |
| UI review runs a `write` scenario on a shared or unknown database, or one that sends real mails/pushes | `manual` without asking; on a local database one question for all `write` scenarios | UI, Ground rules; UI, Start the run |
| UI review asks for a checkpoint "go" before read-only scenarios | No checkpoint: summary, then run; stop only before data changes, a risky start, a login, an unexpected dialog | UI, Start the run |
| Run folder `.crosscheck/` shows in `git status` or gets committed | Added once to `$(git rev-parse --git-path info/exclude)` before the first write | UI, Test plan |
| crosscheck's UI review used although the repository has its own UI-review skill, or phase 10 then shown as "skipped" | The repository's skill wins (rule 4); Jira still only through the connector. It is read as a file, so Claude prints phase 10; after a phase-9 yes the hook never labels 10 "skipped" | UI, intro; W, Phase display; hook |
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
| Phases 7–12 missing when Codex found nothing | No skill or Codex call happens in those phases | hook shows phase 12 (7, 8, 10, 11 as skipped, 9 without a note) at the final `git diff --cached --stat` after the Codex review |
| Permission prompts or denials when the phase is written to a file | Claude Code treats files under `~/.claude/` as sensitive | status reads phase lines from the transcript; never write state files (W, Phase display) |
| Codex fix check shown as phase 6 | The fix-check prompt itself contains the word "review" | prompts start with `crosscheck phase 6` / `crosscheck phase 11`; hook checks 11 first |
| `codex: not found` / Codex "not ready" in IDE sessions | IDE-launched sessions lack `/opt/homebrew/bin` on `PATH` | W, Codex setup block exports the usual Codex locations in every command |
| `unexpected EOF while looking for matching '` | A here-doc inside `$(...)` breaks in macOS's bash 3.2 when the text contains an apostrophe | comment bodies go through a temp file (`skills/pr-comments/references/*.md`) |
| Bitbucket comments without line, reply parent or resolved state | The Atlassian connector drops these fields unless asked, even with `view: "full"` | `references/bitbucket.md` lists the explicit `responseFields` |
| Demo: `Browser is already in use for <profile>` | Another session's Playwright MCP holds the persistent browser profile | the skill hands over manual steps and leaves the other browser alone; for headless tests use a separate `--isolated` MCP config (`--mcp-config … --strict-mcp-config`) |
| Headless test run (`claude -p`) never ends, or wakes up again after the server is stopped | A background server started by Claude keeps the run open; stopping it re-invokes Claude with the task notification | wait for the first `"type":"result"` line in the stream, then stop the server and ignore later output |
| Demo screenshot `demo-step1.png` appears in the repository root | Playwright MCP resolves a bare `filename` against the working directory, not its `--output-dir` | shared browser.md, Screenshots: always an absolute path |
| Phases 9 and 10 shown again before 11 in a second Codex fix round | Gap filling started at the last phase shown (8), not the highest one in the run | hook fills only phases above the highest shown in the run |
| crosscheck fails to load: dependency "superpowers" not installed | A claude.ai-synced superpowers copy does not satisfy a marketplace dependency and blocks the auto-install | install `superpowers@claude-plugins-official` explicitly, or set `"syncClaudeAiPlugins": false` |

## Do not break

The hook and the status line find their way by these exact strings. Change them only together with `scripts/post-tool.sh` and `scripts/statusline.sh`:

- `▶ crosscheck · Phase <n>/12 <name>` (phase lines; `/10` lines of sessions started before 1.0.0 are still read, their 9 and 10 as 11 and 12)
- `✔ crosscheck · done` (ends a run)
- `🔁 Using crosscheck:workflow v<version>` (announce line)
- `crosscheck:ui-review` as a Skill call (the hook shows phase 10)
- `crosscheck phase 6` / `crosscheck phase 11` (first line of the Codex prompts)
- `echo "crosscheck phase 9: <yes|no>: <reason>"` (the phase-9 decision; the hook shows 9 with the decision and, on no, 10 as skipped)
- `crosscheck hook: the user has been shown` (hook note to Claude)
- `crosscheck version:` (SessionStart context line)
- `git diff --cached --stat` (the phase-12 staging check in the skill: the hook shows phase 12 when it sees this command after the Codex review)

The hook's state file `$TMPDIR/crosscheck-hook/<session id>.phase` (last phase shown, `mkdir` lock beside it) is what prevents duplicate phase lines; the transcript alone is written too late for that.

## Checking a fix

- **Hook:** pipe a fake PostToolUse input into `scripts/post-tool.sh` with a small transcript (`jq -cn` lines of `assistant` tool_use/text entries and `attachment` entries of type `hook_system_message`), and compare the `systemMessage`.
- **Whole workflow:** in an empty temp git repo with a `CLAUDE.md` rule and an unrelated uncommitted change, run a headless session and read its stream:

  ```bash
  claude -p "<small coding task>. This is a small task: condense design and plan. I approve the obvious design up front, do not ask me questions, choose sensible defaults and run the whole workflow to the end without waiting for me." \
    --max-turns 150 --output-format stream-json --verbose --include-hook-events \
    --allowedTools "Bash,Read,Edit,Write,Glob,Grep,Skill,Agent,TodoWrite,TaskCreate,TaskUpdate,TaskList" > run.log
  ```

  Check: phase lines 1–12 in order (hook `hook_system_message` attachments in the session transcript plus Claude's text), the skills invoked, the three required lines in every subagent prompt, the Codex prompt marker and scope, `git status --short` (only task files staged, nothing committed), and no AI names in the changed files. One run costs about 1–1.50 $.
- **Demo:** a temp repo with a small static page, an uncommitted change and a `CLAUDE.md` start command (`python3 -m http.server <port>`). Three headless runs: "show me the change in the browser" (expect the script and the pace question, no browser action); "… go step by step, start right away" (expect one step block with a screenshot, then the turn ends at `Your verdict?`); "… run all steps at once …" (expect all step blocks without verdict lines and one closing verdict request). About 0.20–0.35 $ per run.
- **UI review:** `setup-app.sh`-style temp repo: two static pages sharing one helper, a `CLAUDE.md` start command, and an uncommitted change to the helper that breaks the second page. Prompt "Do a UI review of my change." Check: Skill `crosscheck:ui-review`, a plan in `.crosscheck/ui-review/<branch>/` with ticket and regression scenarios, no checkpoint question, the broken page reported as a regression `fail` with screenshot, `git status` unchanged. About 0.50 $.
- **12 phases:** run the whole-workflow check twice: a UI change (expect phase 9 "yes", `crosscheck:ui-review` as phase 10) and a backend-only change (expect `Phase 10/12 UI review · skipped (<reason>)`, no browser calls). Hook: a scripted test feeding fake transcripts covers the order, the gap fill, silence during UI-review and demo fixes, the second fix round (8 after 11) and `/10` sessions.
