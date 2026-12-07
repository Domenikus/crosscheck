---
name: workflow
description: Use for every coding task (features, bug fixes, refactorings, any change to code or tests) - superpowers implements and reviews, then Codex reviews a second time. Not for questions, research, config or docs-only tasks.
---

# Crosscheck Workflow

Superpowers builds and reviews the change, Codex then reviews it independently, and you decide what to do with Codex's findings. Use it for every task that changes code or tests; if unsure whether a task counts, ask the user.

## Hard rules

These override any superpowers skill, plan or template.

1. **No commits** unless the user explicitly asks in this session, also no checkpoint, WIP or per-task commits that superpowers skills would make. Where a skill says "commit", stage instead (rule 5) and note it in the progress report.
2. **No force push** unless explicitly asked; offer a forward commit or a new branch instead.
3. **Every subagent prompt** (implementer, reviewer, fixer) contains these lines verbatim:
   > Do not run `git commit`, `git push`, or any history-rewriting git command. Leave all changes uncommitted in the working tree.
   > Do not run `git add` yourself. End your report with the list of every file you created, changed, moved or deleted.
   > Never name yourself or any AI tool, and never mention AI assistance, in code comments, docstrings, commit messages or any other text that ends up in the repository.
4. **Repo instructions win** over superpowers defaults (`CLAUDE.md`, guideline folders, project skills).
5. **Stage exactly what the task touches.**
   - Before the first file changes, save `git status --short` as the baseline. Its paths are pre-existing changes: never stage them.
   - After each implementation task and each fix, `git add -- <paths>` for exactly the files the task created, changed or deleted (a move: both paths). Subagents report their files; only you stage.
   - Plans and specs stay untracked: `docs/superpowers/specs/`, `docs/superpowers/plans/` and any other design or plan document written for the task, unless the user asks for that file in git. This overrides `brainstorming`'s "committed".
   - Never `git add -A`, `git add .`, `git commit -a` or `git add -f`; tell the user about a gitignored task file.
   - **Check before phase 6 and in phase 12** with `git status --short`: task files staged (`A`/`M`/`D`/`R` in the first column), plans and specs `??` (unstage with `git restore --staged -- <path>`). Stage any other task file still `??` or partly unstaged; show unsure paths to the user instead.
6. **No self-attribution.** Write everything others will read as the developer would. Never name yourself or an AI tool or model (Claude, Anthropic, Codex, OpenAI, ...) or imply AI generation, assistance or review in commit messages and trailers (no AI `Co-Authored-By:`, no "Generated with", no robot emoji), branch names, PR/MR titles and descriptions, code comments, docstrings, test names, changelogs, docs, PR/MR replies or tracker text. This overrides any tool default. Naming a tool is fine only where the change is about that tool. Check the text before committing, pushing or posting.
7. **Jira, Confluence and Bitbucket only through the claude.ai Atlassian connector** (`mcp__claude_ai_Atlassian_MCP__*`, load with `ToolSearch`): no tokens, REST, scripts or IDE plugins, even if the repository offers them, and read-only unless the user asks; the one standing exception is the decisions comment (see "Decision log"). If the task, the branch name (`ABC-123`) or a PR refers to a Jira issue, read it in phase 1 (`getJiraIssue`; linked Confluence pages with `getConfluenceContent`). Connector missing → tell the user to connect "Atlassian" in claude.ai settings → Connectors, and continue without the ticket.

## Phases

| # | Phase | Skill / command |
|---|---|---|
| 1 | Design | `superpowers:brainstorming` |
| 2 | Plan | `superpowers:writing-plans` |
| 3 | Implement | `superpowers:test-driven-development` with `subagent-driven-development` (default) or `executing-plans` (user wants inline) |
| 4 | Superpowers review | `superpowers:requesting-code-review` on the whole change, findings with `receiving-code-review` |
| 5 | Verify | `superpowers:verification-before-completion` |
| 6 | Codex review | `codex-companion task`, read-only, by the rules of `crosscheck:review` |
| 7 | Triage | `superpowers:receiving-code-review` |
| 8 | Fix + re-verify | `test-driven-development`, `verification-before-completion` |
| 9 | UI check | decide: does the change show in the UI, and can the app run? |
| 10 | UI review | `crosscheck:ui-review` (or the repository's own UI-review skill) |
| 11 | Codex fix check | `codex-companion task`, read-only |
| 12 | Finish | report; offer `crosscheck:demo` when the change is visible in the UI; `finishing-a-development-branch` only if asked |

- **Invoke the skills, don't imitate them:** load each phase's skill with the Skill tool and follow it. Phases 3, 4 and 5 always invoke theirs, also for small tasks; phase 3 invokes `superpowers:test-driven-development` itself, also when subagents implement. Only when the user calls the task small may phases 1 and 2 be condensed without their skills.
- **Two reviews, in order:** superpowers first (per-task reviews in phase 3, whole change in phase 4), its findings fixed, then Codex. Codex never replaces it, and `crosscheck:review` is not used for phase 4.
- Phases 4, 5, 6 and 9 are never skipped (6 only when Codex is out of tokens); phase 11 runs whenever phase 7, 8 or 10 confirmed or changed something.

## Advisor (start of phase 1)

Claude Code's advisor tool lets you consult a stronger model; only the user can turn it on (`/advisor <model>`). It is on when an advisor tool is in your tool list.

- **Already on:** do not ask; say so in one line.
- **Off:** ask for every task, small ones included, before invoking `brainstorming` or doing any design work: whether to use it (with `AskUserQuestion` when available), with a recommendation and its reason from the task: **recommend it** for design-heavy or risky work (architecture or cross-cutting changes, several viable designs, unclear requirements, security, data migrations, concurrency, larger multi-file changes); **recommend against it** for small, mechanical or well-specified changes (extra tokens, little gain). On yes, ask the user to run `/advisor <model>` with a model stronger than this session's and wait until they confirm; on no, continue without it. If the user said up front not to ask questions, do not ask: continue without it and say so.
- **When on, consult it** for the design decision (phase 1), the plan (phase 2), findings disputed between you and Codex (phase 7), and whether a UI review makes sense (phase 9).
- The phase-12 report says whether the advisor was on and where it was consulted.

## Decision log (when a Jira ticket is known)

When the task, branch name or PR names a Jira issue that the connector can read, record every decision the user makes, as it happens, from phase 1 on: one line each with the phase. Decisions are: the design chosen (and options rejected) in phase 1; condensing phases 1–2 for a small task; plan approval or changes; inline vs. subagent implementation; scope the user added or excluded; review findings left to the user and their answer; anything else the user decided when asked.

In phase 12, draft one comment for the ticket: a heading `Decisions for <KEY>` and the list, each decision with the user's reason when they gave one. Write it as the developer's own note: English (UI labels as in the app, English meaning in parentheses), no names of AI tools or of this workflow (rule 6), so leave out process decisions such as the advisor, and say "review" instead of naming the reviewer. Jira has no draft mode, so show the draft and post it with `addOrEditJiraIssueComment` (markdown) only after the user's explicit go-ahead for this draft; a blanket "approved up front, don't ask" does not count: then report "decisions comment not posted (no approval)". A re-run posts a new comment instead of editing an old one. No decisions → no comment. Connector missing → report "decisions not posted to Jira". Workflow stopped early → still offer the comment with the decisions so far.

## Phase display

The plugin's PostToolUse hook shows the user `🔁 Using crosscheck:workflow v<version>`, phase 1, every phase it recognizes from a superpowers skill, `crosscheck:ui-review`, a Codex command or the phase-9 `echo` (9 with the decision; on no also 10 as skipped), and phase 12 at the final staging check (`git diff --cached --stat`) after the Codex review, filling in passed-over phases (a condensed phase 2 included: never print that one yourself). Each time you get a note `crosscheck hook: the user has been shown ...`; do not repeat those lines.

Print the rest yourself, on a line of its own, exactly in this form: `**▶ crosscheck · Phase <n>/12 <name>**`, plus a detail when useful (`· task 2/5`, `· waiting for Codex`, `· skipped (<reason>)`). Names: 1 Design, 2 Plan, 3 Implement, 4 Superpowers review, 5 Verify, 6 Codex review, 7 Triage, 8 Fix + re-verify, 9 UI check, 10 UI review, 11 Codex fix check, 12 Finish. This covers changed details, phases 7, 8 and 11 when there is nothing to triage or fix (`· skipped (<reason>)`), 7 and 8 worked without a skill, 10 when the repository's own UI-review skill runs (it is read as a file, so the hook cannot see it), and 12 before the final report. Never print 9 yourself: the phase-9 `echo` shows it. All 12 phases must appear in order; check before the report.

If no hook note arrives after this skill loads, print `**🔁 Using crosscheck:workflow v<version>**` yourself as the first line (version from the `crosscheck version:` context line, else `jq -r .version "<base directory>/../../.claude-plugin/plugin.json"`) and all phase lines.

End the last message of phase 12 (after the report, or after the demo and its fixes), or the message where the user stops the workflow, with `**✔ crosscheck · done**` as the last line; print no phase lines after it. Fixes during the UI review (phase 10) and the demo (phase 12) run inside that phase: print no phase lines for them. The status line reads these lines from the transcript: never write state files.

## Codex (phases 6 and 11)

Start every Codex command with this setup (shell state does not persist between calls):

```bash
export PATH="/opt/homebrew/bin:/usr/local/bin:$HOME/.local/bin:$PATH"
CODEX_COMPANION=$(ls ~/.claude/plugins/cache/openai-codex/codex/*/scripts/codex-companion.mjs 2>/dev/null | sort -V | tail -1)
[ -z "$CODEX_COMPANION" ] && CODEX_COMPANION=~/.claude/plugins/marketplaces/openai-codex/plugins/codex/scripts/codex-companion.mjs
```

- Check readiness first: `node "$CODEX_COMPANION" setup --json`. Script or CLI missing, or not logged in → stop and tell the user to run `/plugin install codex@openai-codex`, `/codex:setup` and `!codex login`.
- Run review and fix check with `run_in_background: true` and `timeout: 1800000`, then wait for the notification without polling (`status` / `result` if needed). Never `--write`: Codex only reviews, you fix.
- Show the user Codex's output verbatim before acting on it.
- **Out of tokens** (usage or rate limit, quota, credits, HTTP 429) is the only reason to skip a Codex phase; timeouts, crashes or "too slow" mean stop and tell the user. Make one attempt, no retry loop and no substitute reviewer. Tell the user at once: `⚠️ Codex review skipped: Codex is out of tokens (<exact error line>). The change has only been reviewed by superpowers. Re-run later: ask Claude to run crosscheck phase 6 again.` Skipping 6 skips 7, 8 and 11 (phases 9 and 10 still run); skipping only 11 leaves the fixes of phases 8 and 10 unchecked. Repeat the warning in the report under "Not reviewed by Codex".

### Phase 6: Codex review

Scope: normally `the uncommitted changes of this working tree (staged, unstaged and untracked files) compared with HEAD`; for work committed on a feature branch `git diff <main branch>...HEAD` (the branch PRs target). Leave out the baseline paths and the plans and specs. Codex cannot read Jira, so pass the decision log in the prompt. `<base directory>` is this skill's base directory, shown when it loaded.

```bash
REVIEW_SKILL="<base directory>/../review/SKILL.md"
[ -f "$REVIEW_SKILL" ] || REVIEW_SKILL=$(ls ~/.claude/plugins/cache/*/crosscheck/*/skills/review/SKILL.md 2>/dev/null | sort -V | tail -1)
PROMPT="$(cat <<'EOF'
crosscheck phase 6: Codex review (read-only). Do not modify any files.

Review the change below by following the review instructions after the line
"Review instructions (crosscheck:review)" exactly: load the repository's own rules,
apply the review priorities, and answer in the output format given there.
The scope is given here, so skip section 1 of the instructions.

Scope: <scope>
Leave out these paths, they are not part of the change: <baseline paths; plan/spec paths>
Documented decisions (Jira <KEY>): <the decision log so far, one per line, or "none">

Review instructions (crosscheck:review):
EOF
)"
node "$CODEX_COMPANION" task --fresh "$PROMPT

$(cat "$REVIEW_SKILL")"
```

If the review skill is not found, tell the user, run the built-in `node "$CODEX_COMPANION" review --wait --scope working-tree` (or `--base <main branch>`) and note it in the report. Add an `adversarial-review` (same scope flags plus focus text) only when the user asks for a design challenge.

### Phase 7: Triage

Use `superpowers:receiving-code-review`; Codex is a reviewer, not an authority. For each finding read the cited code, classify it as confirmed, disputed (with the technical reason) or out of scope (pre-existing or unrelated), and present a table: finding, verdict, reason, action. Fix confirmed in-scope findings; ask before design changes or touching files outside the task.

### Phase 8: Fix and re-verify

Fix with TDD (failing test first where testable), stage (rule 5), and run `verification-before-completion` again for fresh evidence. Note per finding what changed (files, tests) or why it was disputed.

### Phase 9: UI check

Decide, without asking, whether a UI review makes sense: yes when the change can show in the browser (views, frontend code, styles, routes and their controllers, translations, endpoints the UI calls); no for backend-only, test, config or docs changes. Whether the app can start is not part of the decision: the UI review handles that. With the advisor on, consult it. Always record the decision, also when Codex found nothing, before any further step, with exactly one Bash call: `echo "crosscheck phase 9: <yes|no>: <reason>"` (the reason as plain text: no quotes, backticks or `$`). The hook shows it as phase 9 and, on no, phase 10 as skipped.

### Phase 10: UI review

On yes, invoke `crosscheck:ui-review`, or the repository's own UI-review skill (rule 4; Jira still via the connector). It runs straight through, stopping only where the skill says. Each `fail`: verify as in phase 7, fix (regression test where possible), `verification-before-completion`, stage, re-run the failed scenarios; at most two rounds. `blocked` and `manual` are reported, not fixed. The app cannot start or no browser works → the skill's plan-only mode: its test steps go into the phase-12 report as manual steps, and nothing is fixed.

### Phase 11: Codex fix check

Skip only if phase 7 confirmed nothing and phases 8 and 10 changed nothing. Every Codex finding goes into exactly one of the two lists; fixes from the UI review go into a third:

```bash
node "$CODEX_COMPANION" task --fresh "$(cat <<'EOF'
crosscheck phase 11: fix verification (read-only). Do not modify any files.

A previous Codex code review of the working-tree changes in this repository
reported the findings below. Claude has since worked on them. For EACH item below, inspect the current code and answer:
FIXED / NOT FIXED / PARTIALLY FIXED, with file:line evidence.
For disputed items, say whether you accept Claude's reasoning (ACCEPTED / REJECTED + why).
Finally, list any NEW problems introduced by the fixes (regressions, missing tests).

Confirmed findings and what Claude changed:
1. <finding as Codex reported it> -> <what was changed, files, tests>

Disputed / out-of-scope findings and Claude's reasoning:
1. <finding> -> <reason>

Problems found in the UI review and what Claude changed (check these fixes too):
1. <scenario and failure> -> <what was changed, files, tests>
EOF
)"
```

All FIXED, disputes ACCEPTED, nothing new → phase 12. NOT or PARTIALLY FIXED, or a new problem → verify as in phase 7, fix, re-verify, run phase 11 once more. Dispute REJECTED → re-check; fix if Codex is right, otherwise leave it to the user. At most two rounds, then report the open items.

## Phase 12: Finish

Run the rule-5 check, then report: what was built; the staged files (`git diff --cached --stat`), plans and specs left untracked, pre-existing changes left unstaged; verification evidence; superpowers findings and their handling; whether the advisor was on and where it was consulted; Codex findings with verdicts and the fix-check result per finding (or "Not reviewed by Codex"); the UI review (decision, results, fixes, what was not run, plan path, PR test steps offer); the decisions comment (draft shown for approval, posted with link, or not posted and why); what is open; the demo (not offered, declined, all steps ok, or open findings).

**Demo.** When the change is visible in the UI, offer `crosscheck:demo` after the report; start it only on a yes. Each `not ok` is a finding: verify it as in phase 7, fix it (regression test where possible), `verification-before-completion`, stage (rule 5), run the Codex fix check with the phase-11 prompt (keep its first line; replace the intro with "The user found the problems below in a manual demo of the working-tree changes."), then re-show only the failed steps. At most two rounds, then report what is open. The report that offers the demo has no done marker; print it after the user declines, or after the last demo round.

Then ask whether to post the decisions comment and whether to commit, push or open a PR, and use `finishing-a-development-branch` (or the repo's own ticket-runner skill) only after the user says so.
