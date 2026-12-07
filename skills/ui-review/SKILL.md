---
name: ui-review
description: Use when the user asks for a UI review, to test or click through a change in the browser, to check a branch or ticket in the running app, or to re-run an earlier UI review - derives scenarios from the diff and the story, writes a test plan, runs it in a browser and judges pass/fail from what it sees. Any repository.
---

# Crosscheck UI Review

Check a change in the running app, not only in code review and unit tests. Derive scenarios from the diff and the story, write them to a test plan, run them in a browser, and report. Start your first message with `🔁 Using crosscheck:ui-review v<version>` (version from the `crosscheck version:` session line), except inside `crosscheck:workflow`, where its phase line is enough.

**The repository's own UI-review skill wins.** If the repository has one (a project skill for UI review or browser testing, or `CLAUDE.md` routes UI reviews to one), follow it instead of this skill; Jira and Confluence still only through the claude.ai Atlassian connector.

Every scenario has one goal:

- `ticket`: the changed behavior works as the story or task describes it.
- `regression`: neighboring screens that share the changed code still work.
- `ui`: per-page checks: console errors, failed requests, server error text, untranslated texts, formats, layout.

## Ground rules

- **Look and report.** Never change code here; inside `crosscheck:workflow` the workflow fixes the findings in its phase 10.
- **Evidence:** never mark a scenario `pass` without having seen the result in the browser. Unclear → `blocked`.
- **Data:** change data only on a local database: records the run creates (named `UIREVIEW_<what>`, or the marker in a free-text field) or records the user named. Delete only what the run created, after asking. Shared or unknown database → `write` scenarios are `manual`.
- **Outgoing traffic:** a step that sends mails, pushes or SMS, or calls external services, runs only if the project memory note or the repository says such traffic is caught locally; otherwise the scenario is `manual`.
- **Database reads** only through a read-only command the project memory note or the repository documents, only on a local database, to prepare scenarios or to confirm what the UI cannot show. The UI result stays the evidence.
- **Credentials:** never read, type or print them (`../../references/browser.md`, Login).
- **Jira and Confluence** only through the claude.ai Atlassian connector, read-only. No writes to any tracker.
- Never commit, switch branches, stop or rebuild containers, or edit the app's configuration.
- Never name yourself or an AI tool in anything left in the app or repository.
- Run files go only to the run folder (step 3).

## 1. Environment and preflight

- **App:** find and start it as `../../references/project-memory.md` describes (paths relative to this skill's base directory). Use the project memory note's environment, URL, database scope and outgoing-traffic notes.
- **Served code:** the app must show the change under review. Check it the way the repository or the note says (a served-copy check, a build step, an upload). Otherwise write `served copy unverified` in the plan header; when a result looks like old code, suspect that first.
- **Migrations and frontend build:** if the change contains migrations, styles or a frontend bundle, check they are applied or built as the repository or note says. Missing → the scenarios that depend on them are `blocked`; never run migrations or builds yourself unless the repository documents them as part of starting the app and the user agreed.
- **Browser:** `../../references/browser.md` (a headless browser is fine). No working browser, or the app cannot start → **plan-only mode**: do steps 2–3, then hand over the plan as manual test steps.

## 2. Understand the change

- **Diff:** base branch as named by the user, else in `CLAUDE.md` / `AGENTS.md` / contributing docs, else `git symbolic-ref --short refs/remotes/origin/HEAD`, else `main` / `master`. Review `git diff --name-status $(git merge-base HEAD <base>)` plus uncommitted changes (`git status --short`). Untracked files count only when they belong to the change; list the others in the plan header as excluded. Read every changed file's diff and enough surrounding code to know what it does.
- **Story:** when a Jira key or link is known (user, branch name, PR): `getJiraIssue` (description, acceptance criteria, reproduction steps), `listJiraIssueComments` (clarifications, test hints, the `Decisions for <KEY>` comment), linked Confluence pages with `getConfluenceContent`. Otherwise the task as stated, a local spec for it, or the diff only; say which in the plan header. Connector missing → tell the user to connect "Atlassian" in claude.ai settings → Connectors, continue without it.
- **Story vs. diff:** every mismatch is an open point, not a failure: the diff changes something the story does not mention, or an acceptance criterion has no matching change.
- **Screens:** map changed files to the screens that show them by the stack's conventions (routes, controllers, pages, templates, components, menu entries). For changed shared code (helpers, styles, shared templates, scripts), grep for every screen that uses the **changed behavior**: these are the regression candidates. Purely additive changes (a new function, a new option no caller uses) make no caller a candidate; name them in the plan with the reason.

## 3. Test plan

Run folder: `<repo>/.crosscheck/ui-review/<branch with / replaced by _>/`. Before the first write, make sure `.crosscheck/` is in the repository's local exclude file (`git rev-parse --git-path info/exclude`; add the line once), so nothing appears in `git status` or a commit. Write `test-plan.md` there following `references/test-plan-template.md`; screenshots go to `screenshots/` beside it.

- **Full scenarios** for every screen the story names or the change touches directly: the story behavior (each with its `Source`), the relevant edge cases, regressions within the same screen.
- **One smoke scenario** per other screen that uses changed shared behavior: open it, it loads, the per-page checks pass. More than 12 such screens: one per distinct way the code is called, plus those the story names; list the rest under `Callers Not Covered`.
- The per-page checks of `references/pitfalls.md` apply to every visited page; they are scenarios only when the change targets them.
- Flags: `write` (changes data), `dialog` (opens a native dialog), `manual` (the skill cannot or must not run it; give the reason: shared or unknown database, outgoing traffic not caught, another user or language, missing test data, not observable in the browser).
- Destructive or bulk operations (mass updates, deleting or migrating real data) are always `manual`, even on a local database; plan a read-only scenario for the page instead.
- Background jobs that produce a result (documents, mails, imports): add the job call as a step only if the repository or note documents a command safe to run locally; it makes the scenario `write`. Otherwise `manual`.
- Fill `PR Test Steps` from the full scenarios with generic test data: no names, IDs or other personal data from a local database.

## 4. Start the run

No checkpoint: print a short summary (plan path, scenarios per goal and type, `write`/`dialog`/`manual` scenarios, data the run will create, open points, plan-only mode if it applies) and start with the read-only scenarios.

Stop and ask only for:

- **Data changes:** before the first `write` scenario, one question listing all `write` scenarios and the data they create or change. Yes → they run; no → they become `manual`.
- an app start that is not plainly safe (`../../references/project-memory.md`), a login, an unexpected dialog, a certificate warning for a host that is not local.

## 5. Run

For every scenario that is not `manual`, in plan order:

1. Open the scenario URL, set the preconditions (popups and opener state: `references/pitfalls.md`).
2. Before a `dialog` step, prepare the dialog handling (`../../references/browser.md`).
3. Perform the steps, compare with `Expected`, and apply the per-page checks on every page visited.
4. Screenshot every `fail` and the final state of every full `ticket` scenario to `screenshots/<ID>-run<N>.png` (absolute path).
5. Append the result line: `Run <N> (<YYYY-MM-DD HH:MM>): pass | fail | blocked | manual – <observation>; screenshot: <path or ->`.

Update the plan file after every scenario, so an interrupted run keeps its results. After the run, list the `UIREVIEW_` records created and ask before deleting them.

## 6. Report

Findings first, by severity, grouped by goal (`ticket`, `regression`, `ui`). Each: scenario ID and title, URL, what happened vs. what was expected, screenshot path, the likely file and line when the diff makes it evident. Then:

- a table of all scenarios: ID, goal, type, result
- `manual` scenarios with their steps, `blocked` ones with the reason
- open points (story vs. diff)
- the offer to use the plan's `PR Test Steps` in the pull request
- the project memory note offer, when `../../references/project-memory.md` says so

If a section has no entries, write `None.`

## 7. Re-run

When asked to re-run (after a fix; all scenarios, or only `fail` and `blocked`): repeat the preflight including the served-code check, run the existing scenarios (do not regenerate them unless asked), append `Run <N+1>` lines and keep the earlier ones, and report only what changed plus the findings still open.
