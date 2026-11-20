---
name: workflow
description: Use for every coding task (features, bug fixes, refactorings, any change to code or tests) - implementation and first review by superpowers, second review by Codex (codex:review). Not for questions, research, config or docs-only tasks.
---

# Crosscheck Workflow

Superpowers builds and reviews the change. Codex then does a second, independent review. Claude decides what to do with Codex's findings.

**Use this for every coding task** — any task that changes code or tests (features, bug fixes, refactorings). Not for pure questions, research, code reviews of existing work, config, or docs-only changes. If unsure whether a task counts, ask the user.

## Hard rules (apply to every phase)

These override anything a superpowers skill, plan, or subagent template says:

1. **No commits.** Never run `git commit` unless the user explicitly asks for it in this session. This includes "checkpoint", "WIP", and per-task commits that superpowers skills (e.g. subagent-driven-development, executing-plans) would normally make.
2. **No force push.** Never run `git push --force` / `--force-with-lease` unless the user explicitly asks. If history needs fixing, offer a forward commit or a new branch instead.
3. **Subagents are told too.** Every subagent prompt (implementer, reviewer, fixer) must contain these lines verbatim:
   > Do not run `git commit`, `git push`, or any history-rewriting git command. Leave all changes uncommitted in the working tree.
   > Do not run `git add` yourself. End your report with the list of every file you created, changed, moved or deleted.
   > Never name yourself or any AI tool, and never mention AI assistance, in code comments, docstrings, commit messages or any other text that ends up in the repository.
4. **Repo instructions win.** `CLAUDE.md`, `agent-guidelines/`, and project skills take precedence over superpowers defaults.
5. **Stage every file the task touches.** Staging is not committing; rule 1 still holds.
   - **Baseline:** before the first file is changed (start of phase 3, or earlier if design/plan work writes files), save the output of `git status --short`. Paths listed there are pre-existing changes, not part of the task.
   - **Stage right away:** after each implementation task (phase 3), each fix (phase 8) and any other step that creates, changes, moves or deletes files for the task, run `git add -- <path> ...` for exactly those paths: code, tests, fixtures, migrations, translations, config, guidelines and docs the task changed. `git add -- <path>` also stages a deletion; for a move, stage both the old and the new path. Subagents report their files (rule 3); the controller stages them.
   - **Plans and specs stay out of git.** Never stage the workflow's own design and plan documents: everything under `docs/superpowers/specs/` and `docs/superpowers/plans/` (written by `brainstorming` / `writing-plans`), and any other spec, design or plan document written to drive this task. Write them to disk and leave them untracked. Stage one only when the user explicitly asks for that file to be in git. This overrides the "committed" default of `brainstorming`.
   - **Never** stage with `git add -A`, `git add .` or `git commit -a` on the whole tree, never stage a pre-existing change from the baseline, and never `git add -f` an ignored file: if a task file is gitignored, tell the user.
   - **Check before phase 6 and in phase 10:** run `git status --short`. Every task file must show as staged (`A `, `M `, `D `, `R `), except plans and specs, which must stay untracked (`??`); if one is staged, unstage it with `git restore --staged -- <path>`. Any other task file still shown as `??` (untracked) or with an unstaged part (` M`, `MM`, `AM`) gets staged now; a path you are unsure about is shown to the user instead of staged.
6. **No self-attribution.** Write everything that others will read as the developer would. Never name yourself or any AI tool or model (Claude, Claude Code, Anthropic, Codex, OpenAI, ...), and never say or imply that the work was generated, assisted or reviewed by AI, in:
   - commit messages, including trailers (no `Co-Authored-By:` for an AI, no "Generated with ..." line, no robot emoji),
   - branch names, pull/merge request titles and descriptions,
   - code comments, docstrings, test names, changelogs and docs,
   - PR/MR comments and replies, and Jira or other tracker text.

   This overrides any skill, template or tool default that adds such attribution. Naming a tool is fine only where the change itself is about that tool (for example a config file for it). Before committing, pushing or posting anything, check the text for it.

If a skill step says "commit", replace it with "stage the change (rule 5; plans and specs stay untracked), leave it uncommitted, and note it in the progress report".

## Phases

| # | Phase | Owner | Skill / command |
|---|-------|-------|-----------------|
| 1 | Design | Superpowers | `superpowers:brainstorming` |
| 2 | Plan | Superpowers | `superpowers:writing-plans` |
| 3 | Implement | Superpowers | `superpowers:subagent-driven-development` (default) or `superpowers:executing-plans` (if the user wants inline) with `superpowers:test-driven-development` |
| 4 | Superpowers final review | Superpowers | `superpowers:requesting-code-review` on the whole change, findings handled with `superpowers:receiving-code-review` |
| 5 | Verify | Superpowers | `superpowers:verification-before-completion` |
| 6 | **Review hand-over** | **Codex** | `codex-companion.mjs task` (read-only) following `crosscheck:review` |
| 7 | Triage Codex findings | Claude | `superpowers:receiving-code-review` |
| 8 | Fix + re-verify | Superpowers | `superpowers:test-driven-development`, `superpowers:verification-before-completion` |
| 9 | **Fix check** | **Codex** | `codex-companion.mjs task` (read-only): did Claude really fix the findings? |
| 10 | Finish | User decides | `superpowers:finishing-a-development-branch` (only if asked) |

Phases 1-5 run exactly as the superpowers skills describe, with the hard rules above plus:

- **Two reviews, in order.** Superpowers reviews first (per-task spec/quality reviews during implementation, then its final whole-change review in phase 4). Fix what it finds. Only then hand over to Codex for a second, independent review. Codex does not replace the superpowers review.
- If the task is small and the user says so, brainstorming/plan may be condensed, but phases 4, 5, 6 and 9 are never skipped (only exception: Codex out of tokens, see below).
- **Invoke the skills, don't imitate them.** When a phase starts, load its skill with the Skill tool and follow it. Doing the steps "by hand" from memory does not count. Phases 3, 4 and 5 always invoke their skill, also for small tasks: 3 `superpowers:test-driven-development` (plus `subagent-driven-development` or `executing-plans` when there is a written plan), 4 `superpowers:requesting-code-review`, 5 `superpowers:verification-before-completion`. Only phases 1 and 2 may be condensed without invoking `brainstorming` / `writing-plans`, and only when the user said the task is small.

## Jira and Bitbucket: only through the Atlassian connector

When the task, the branch name (a key like `ABC-123`) or a pull request refers to a Jira issue, read it in phase 1 as input for the design: `getJiraIssue` (with its comments and linked Confluence pages, `getConfluenceContent`, when they matter). Bitbucket pull requests are read the same way (see `crosscheck:pr-comments`, `references/bitbucket.md`).

- **Required:** the claude.ai Atlassian connector (tools `mcp__claude_ai_Atlassian_MCP__*`, load them with `ToolSearch`). If it is not available or needs authentication, tell the user to connect "Atlassian" in their claude.ai settings under Connectors, then start a new session; until then continue without the ticket and say so.
- **No other access path** for Jira, Confluence or Bitbucket: no API tokens, `curl`/REST calls, Jira scripts or IDE plugins, also not when the repository offers them.
- **Read-only:** never comment on, transition, edit or create Jira issues, and never write to Bitbucket, unless the user asks for that step.

## Phase tracking (always visible)

The user must always see that this skill is running, in which version, and which phase is running. The plugin's PostToolUse hook does most of this; you add what it cannot detect.

**Shown by the hook** (as messages to the user; you get a context note `crosscheck hook: the user has been shown ...` each time):
- when this skill loads: `🔁 Using crosscheck:workflow v<version>` and `▶ crosscheck · Phase 1/10 Design`
- when a phase starts with a step the hook recognizes: 1 `brainstorming`, 2 `writing-plans`, 3 `test-driven-development` / `subagent-driven-development` / `executing-plans`, 4 `requesting-code-review`, 5 `verification-before-completion`, 6 the Codex setup/review command, 7 `receiving-code-review` after the Codex review, 8 TDD / verification after the Codex review, 9 the Codex fix-check command, 10 `finishing-a-development-branch`.

When the hook shows a phase and phases before it have not appeared yet, it shows them too (2 right after 1 as `· condensed`, others as `· skipped`). After the Codex review there is no hook trigger when there is nothing to triage or fix: then print 7, 8 and 9 yourself with `· skipped (<reason>)` before banner 10.

Do not repeat a line the hook has shown. If no hook note arrives after this skill loads (hook not running), print the announce line yourself as the first line: `**🔁 Using crosscheck:workflow v<version>**`, the version from the SessionStart context line `crosscheck version: <version>`, else `jq -r .version "<base directory>/../../.claude-plugin/plugin.json"`, else `version unknown`; and print all banners below yourself.

**Printed by you**, as a line of its own, exactly in this form (the status line finds the phase by this text):
`**▶ crosscheck · Phase <n>/10 <Phase name>**` plus a short detail when useful, e.g. `· task 2/5`, `· waiting for Codex`, `· condensed`, `· skipped (<reason>)`.
Phase names: 1 Design, 2 Plan, 3 Implement, 4 Superpowers review, 5 Verify, 6 Codex review, 7 Triage, 8 Fix + re-verify, 9 Codex fix check, 10 Finish.
- every phase the hook did not show: a condensed phase 1/2 (`· condensed`), skipped phases (`**▶ crosscheck · Phase 7/10 Triage** · skipped (Codex found nothing)`), phase 7/8 when you work on Codex findings without invoking a skill, and phase 10 before the final report;
- a changed detail of the current phase (`· task 2/5`, `· waiting for Codex`).

**All 10 phases appear, in order**, from the hook or from you: a small task with no Codex findings still shows 1, 2, 3, 4, 5, 6, 7 (skipped), 8 (skipped), 9 (skipped), 10. Before the phase-10 report, check that 1-10 all appeared; print any missing one as `· skipped (<reason>)`.

**Status line.** Nothing to write: the status line script (`scripts/statusline.sh` of the `crosscheck` plugin, set as `statusLine` in `~/.claude/settings.json`) reads the last phase line (yours or the hook's) from the session transcript. Do not create state or phase files.

**Done.** End the phase-10 report, or the message where the user stops the workflow, with the line `**✔ crosscheck · done**` as the very last line. It clears the status line and stops the hook. After it, print no more banners.

## Exception: Codex is out of tokens

If a Codex run (phase 6 or phase 9) fails because Codex has **no tokens / usage left** — the output or error mentions a usage limit, rate limit, quota, insufficient credits, or HTTP 429 — that Codex phase may be skipped. Nothing else qualifies: not installed, not logged in, timeouts, crashes, or "it takes too long" still mean **stop and tell the user**.

When skipping:

1. **Tell the user immediately**, in its own clearly visible message, before continuing:
   > ⚠️ Codex review skipped: Codex is out of tokens (`<exact error line>`). The change has only been reviewed by superpowers. Re-run later: ask Claude to run crosscheck phase 6 again.
2. Do not retry in a loop or wait for the limit to reset. One attempt is enough.
3. Do not substitute another reviewer as "the Codex review".
4. Continue with the rest of the workflow: if phase 6 was skipped, phases 7-9 are skipped too (no Codex findings to triage or check). If only phase 9 was skipped, the phase-8 fixes stay in place but have not been checked by Codex.
5. Repeat the warning in the phase-10 report under **"Not reviewed by Codex"**, with the reason and the re-run command.


## Phase 6: Hand over to Codex

Codex reviews the change by the rules of this plugin's `crosscheck:review` skill (repository rules, review priorities, numbered findings with `file:line` and review comment). The companion's built-in `review` command takes no instructions, so phase 6 uses its read-only `task` command (without `--write`) with the review skill as the prompt. `crosscheck:review` is used for this Codex review only; phase 4 stays with `superpowers:requesting-code-review`.

**1. Locate the script and check Codex is ready:**

```bash
export PATH="/opt/homebrew/bin:/usr/local/bin:$HOME/.local/bin:$PATH"   # where the Codex CLI usually lives (Homebrew on Apple Silicon / Intel, user bin); IDE-launched sessions often lack these on PATH
CODEX_COMPANION=$(ls ~/.claude/plugins/cache/openai-codex/codex/*/scripts/codex-companion.mjs 2>/dev/null | sort -V | tail -1)
[ -z "$CODEX_COMPANION" ] && CODEX_COMPANION=~/.claude/plugins/marketplaces/openai-codex/plugins/codex/scripts/codex-companion.mjs
node "$CODEX_COMPANION" setup --json
```

If the script is missing or setup says Codex is not ready (CLI missing / not logged in): **stop and tell the user** to run `/plugin install codex@openai-codex`, `/codex:setup`, and `!codex login`. Do not substitute another reviewer silently.

**2. Pick the scope** (first run the staging check from hard rule 5, then look at `git status --short`):

| State | Scope line for the prompt |
|-------|-------|
| Implementation is uncommitted (the normal case, since we don't auto-commit) | `the uncommitted changes of this working tree (staged, unstaged and untracked files) compared with HEAD` |
| Implementation is committed on a feature branch | `git diff <main branch>...HEAD` (the branch PRs target in this repo, see CLAUDE.md or the git status) |

Exclude what is not part of the change: the pre-existing changes from the rule-5 baseline, and the plans and specs (`docs/superpowers/specs/`, `docs/superpowers/plans/`, other plan/spec documents of this task).

**3. Run it in the background** (reviews take minutes). Re-declare the `PATH` export and `CODEX_COMPANION` from step 1 in the same command (shell state does not persist between calls). `<base directory>` is this skill's base directory, shown when the skill loaded:

```bash
REVIEW_SKILL="<base directory>/../review/SKILL.md"
[ -f "$REVIEW_SKILL" ] || REVIEW_SKILL=$(ls ~/.claude/plugins/cache/*/crosscheck/*/skills/review/SKILL.md 2>/dev/null | sort -V | tail -1)
PROMPT="$(cat <<'EOF'
crosscheck phase 6: Codex review (read-only). Do not modify any files.

Review the change below by following the review instructions after the line
"Review instructions (crosscheck:review)" exactly: load the repository's own rules,
apply the review priorities, and answer in the output format given there.
The scope is given here, so skip section 1 of the instructions.

Scope: <scope line from step 2>
Leave out these paths, they are not part of the change: <baseline paths; plan/spec paths>

Review instructions (crosscheck:review):
EOF
)"
node "$CODEX_COMPANION" task --fresh "$PROMPT

$(cat "$REVIEW_SKILL")"
```

Run it with `run_in_background: true`, `timeout: 1800000`, description "Codex review of the implementation". Wait for the completion notification; do not poll. If you need it later: `node "$CODEX_COMPANION" status` / `result`.

If `REVIEW_SKILL` is still empty or missing, do not drop the rules silently: tell the user, then run the built-in review instead (`node "$CODEX_COMPANION" review --wait --scope working-tree`, or `--base <main branch>`) and say in the phase-10 report that Codex reviewed without the crosscheck review rules.

**Optional: adversarial review.** Only if the user asks for a design challenge, additionally run `adversarial-review` with `--scope working-tree` or `--base <main branch>` plus focus text, e.g. `... adversarial-review --wait --scope working-tree challenge the retry and error handling design`.

**4. Show the user the Codex output verbatim** (all findings, file:line references unchanged) before acting on it.

## Phase 7: Triage the Codex findings

Use `superpowers:receiving-code-review`. Codex is an external reviewer, not an authority. For **each** finding:

1. Read the cited code and verify the claim.
2. Classify: **confirmed** (real bug / guideline violation), **disputed** (wrong, with technical reason), or **out of scope** (pre-existing or unrelated).
3. Present the triage as a table: finding, verdict, reason, planned action.

Fix confirmed findings directly when they are clearly in scope. Ask the user before acting on anything that changes the design or touches files outside the task.

## Phase 8: Fix and re-verify

- Fix via TDD (failing test first where the finding is testable).
- Stage every file the fix created, changed or deleted (hard rule 5).
- Re-run `superpowers:verification-before-completion` — fresh test/lint output, not memory.
- Keep a list per finding: what was changed (files, tests added) or why it was disputed. Phase 9 needs it.

## Phase 9: Codex checks the fixes

Codex verifies that the confirmed findings are actually fixed and that the fixes did not break anything. Skip only if phase 7 confirmed zero findings **and** nothing was changed in phase 8.

Use the companion `task` command **without `--write`** (it then runs in a read-only sandbox — Codex must not edit code). Run it in the background like phase 6, re-declaring the `PATH` export and `CODEX_COMPANION` from phase 6 step 1:

```bash
node "$CODEX_COMPANION" task --fresh "$(cat <<'EOF'
crosscheck phase 9: fix verification (read-only). Do not modify any files.

A previous Codex code review of the working-tree changes in this repository
reported the findings below. Claude has since worked on them. For EACH item below, inspect the current code and answer:
FIXED / NOT FIXED / PARTIALLY FIXED, with file:line evidence.
For disputed items, say whether you accept Claude's reasoning (ACCEPTED / REJECTED + why).
Finally, list any NEW problems introduced by the fixes (regressions, missing tests).

Confirmed findings and what Claude changed:
1. <finding as Codex reported it> -> <what was changed, files, tests>
2. ...

Disputed / out-of-scope findings and Claude's reasoning:
1. <finding> -> <reason>
EOF
)"
```

Fill in the lists from phase 7/8 — every finding Codex reported must appear in exactly one list. Show the user Codex's answer verbatim.

Then:

| Codex says | Action |
|------------|--------|
| All FIXED, disputes ACCEPTED, no new problems | Go to phase 10 |
| NOT FIXED / PARTIALLY FIXED / new problem | Verify the claim (same rigor as phase 7), fix confirmed ones, re-verify, run phase 9 **once more** |
| Dispute REJECTED | Re-check the code; fix if Codex is right, otherwise leave it for the user to decide |

Maximum two phase-9 rounds. After that, stop and report the open items to the user instead of looping.

## Phase 10: Finish

Run the staging check from hard rule 5 first. Report: what was built, the staged files (`git diff --cached --stat`), the plans/specs left untracked, and any pre-existing changes left unstaged, verification evidence, superpowers review findings and how they were handled, Codex findings with their verdicts, Codex fix-check result per finding (or a **"Not reviewed by Codex"** section if a Codex phase was skipped for lack of tokens), what was fixed, what is left open. Then ask the user whether to commit / push / open a PR — use `superpowers:finishing-a-development-branch` (or the repo's own ticket-runner skill) only after the user says so.

## Common mistakes

| Mistake | Correct behavior |
|---------|------------------|
| Running Codex before tests pass | Phase 5 first; Codex reviews verified code |
| Skipping the superpowers final review because Codex will review anyway | Both run: superpowers (phase 4) first, then Codex (phase 6) |
| Handing Codex unfixed superpowers findings | Fix the superpowers findings first so Codex reviews the improved code |
| Summarizing Codex output away | Show it verbatim, then triage |
| Applying every Codex suggestion | Verify each one; dispute with reasons |
| Silently skipping Codex because it isn't installed | Stop and tell the user how to set it up |
| Skipping Codex for any reason other than "out of tokens" | Only the token/usage-limit exception allows skipping |
| Skipping Codex for lack of tokens without telling the user | Warn immediately and again in the final report |
| Committing to give Codex a clean branch diff | Use the working-tree scope instead |
| Running the built-in `codex-companion review` for phase 6 | Use the read-only `task` with the `crosscheck:review` instructions; the built-in review only as the announced fallback |
| Using `crosscheck:review` for phase 4 | Phase 4 stays `superpowers:requesting-code-review`; `crosscheck:review` is the Codex review's rule set |
| Letting a superpowers skill commit per task | Hard rule 1: leave changes uncommitted |
| Subagent prompt without the three required lines (no commit, no `git add` + file list, no self-attribution) | Hard rule 3: paste all three lines verbatim into every subagent prompt |
| "Co-Authored-By: Claude", "Generated with ..." or a code comment like "added by AI" | Hard rule 6: write as the developer; no AI or tool name, no mention of AI assistance |
| A new file (test, migration, translation, fixture) left untracked | Hard rule 5: `git add` it right after the step that created it; check `git status --short` before phases 6 and 10 |
| `git add -A` / `git add .` to "catch everything" | Stage the task's paths only; pre-existing changes from the baseline stay unstaged |
| Staging the spec or plan (`docs/superpowers/specs/`, `docs/superpowers/plans/`) because `brainstorming` says "committed" | Plans and specs stay untracked unless the user explicitly asks for them in git |
| Subagents running `git add` in parallel | Only the controller stages, from the file lists the subagents report |
| Endless review/fix loops | Max two fix-check rounds, then report |
| Declaring findings fixed without the Codex fix check | Phase 9 confirms it; Claude's own claim is not enough |
| Running the fix check with `--write` | Always without `--write`; Codex only checks, Claude fixes |
| Dropping disputed findings from the fix-check prompt | List every Codex finding, fixed or disputed |
