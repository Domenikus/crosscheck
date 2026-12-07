# Test plan template

The skill writes the plan to `<repo>/.crosscheck/ui-review/<branch>/test-plan.md` (branch with `/` replaced by `_`) and fills the results into the same file. Keep the field names exactly as below: re-runs and the report rely on them.

## Header

```markdown
# UI Review – <branch>

- Branch: <branch>
- Base: <base branch> @ <merge base, short SHA>
- Uncommitted changes: yes (<file>, <file>) | no
- Excluded untracked files: <file>, ... | none
- Story: <KEY> – <summary> | task as stated | local spec <path> | none – diff only (<reason>)
- Confluence: <page id> – <title>, ... | none
- Environment: <name from the project memory note or repository> | App URL: <URL used in the browser>
- Served code: <how checked: ok> | served copy unverified
- Database: local | shared | unknown
- Outgoing traffic: caught locally (<how>) | not caught | none in this change
- Migrations / frontend build: applied | missing <what> | none in change
- Browser tools: Playwright MCP | Claude in Chrome | missing – manual handover
```

## Scenario block

One block per scenario. IDs are stable across re-runs; scenarios added later get the next free ID.

```markdown
### S01 – <title>

- Goal: ticket | regression | ui
- Type: full | smoke
- Source: AC <n> | description | comment <author> <YYYY-MM-DD> | Confluence <page id> | spec <path> | task | diff only
- URL: <relative URL with parameters>
- Role / user: <role> | current session
- Preconditions / test data: <what must exist; records the run creates are named UIREVIEW_...>
- Steps:
  1. ...
- Expected: ...
- Flags: none | write, dialog, manual (<reason>)
- Results:
  - Run 1 (YYYY-MM-DD HH:MM): pass | fail | blocked | manual – <observation>; screenshot: <path or ->
```

Rules:

- `full` scenarios cover the screens the story names or the change touches directly. `smoke` scenarios are one per other screen that uses changed shared behavior: open the page, it loads, the per-page checks pass.
- The per-page checks (`pitfalls.md`) apply to every visited page; they are not separate scenarios unless the change targets them.
- `manual` scenarios are not run; the scenario names the reason. In a run their result line says `manual – <why>`. In plan-only mode keep the real flags and leave `Results` empty.
- `blocked` means the scenario could not be judged (login needed, build missing, precondition data absent). Never count it as pass or fail.

## Closing sections

```markdown
## Additive Shared Changes

- <shared code changed only additively, with the reason no smoke checks were planned>

## Run Notes

- Run <N>: <observations that are not a scenario result: database checks, data the run changed, findings outside the scenarios, cleanup still needed>

## Callers Not Covered

- <screens using changed shared code without a smoke scenario (more than 12), with the call pattern each shares with a covered one>

## Open Points

- <story vs. diff mismatch: the diff changes X, the story does not mention it / AC n has no matching change>

## PR Test Steps

1. <from every full scenario: steps and expected result, UI labels exactly as shown in the app; test data described generically, no names or IDs from a local database>
```

## Example

```markdown
### S01 – Count shown with thousands separator

- Goal: ticket
- Type: full
- Source: task
- URL: /index.html
- Role / user: current session
- Preconditions / test data: none
- Steps:
  1. Open the counter page.
  2. Click "Add 1000".
- Expected: the count shows "1.200", then "2.200".
- Flags: none
- Results:
  - Run 1 (2026-12-07 14:05): pass – 1.200, then 2.200; no console errors; screenshot: .crosscheck/ui-review/feature_x/screenshots/S01-run1.png

### S02 – Smoke: statistics page

- Goal: regression
- Type: smoke
- Source: diff only (shared formatter changed)
- URL: /stats.html
- Role / user: current session
- Preconditions / test data: none
- Steps:
  1. Open the page.
- Expected: page loads; the total is formatted as before; no console errors, server error text or broken layout.
- Flags: none
- Results:
  - Run 1 (2026-12-07 14:07): fail – total shows "54undefined321"; screenshot: .crosscheck/ui-review/feature_x/screenshots/S02-run1.png
```
