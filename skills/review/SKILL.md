---
name: review
description: Strict senior-engineer review of a branch, pull/merge request, git diff or working-tree changes in any repository. Use when the user asks to review code changes, especially when the review should cover bugs, regressions, the repository's own guidelines, architecture, maintainability, readability and missing tests. Read-only.
---

# Crosscheck Review

Review the changes as a strict senior engineer and produce a comprehensive review in one response. Read-only: do not edit, stage, commit or push anything.

## 1. Determine what to review

Use what the user named. Otherwise, in this order:

| The user gave | Diff to review |
|---|---|
| A PR/MR number or URL | Its diff, via the host's CLI if available (`gh pr diff <n>`, `glab mr diff <n>`); if no CLI works, ask for the branch name instead |
| A branch, or nothing while on a feature branch | `git diff <base>...HEAD`, where `<base>` is the branch PRs target: as named by the user, else in `CLAUDE.md` / `AGENTS.md` / contributing docs, else `git symbolic-ref --short refs/remotes/origin/HEAD`, else `main` / `master` |
| "my changes", "the working tree", or a branch with uncommitted work | Also staged, unstaged and untracked changes (`git diff --cached`, `git diff`, `git status --short`) |
| Specific files or a commit range | Exactly that |

State the scope you reviewed (base, head, whether uncommitted changes are included) at the top of the answer.

## 2. Load the repository's own rules

The repository's conventions decide what counts as a guideline violation. Before judging the diff, load what applies to the touched files:

- Agent and contributor instructions: `CLAUDE.md`, `AGENTS.md`, `CONTRIBUTING.md`, also in the subfolders of touched files. If they contain a routing table or index ("for task X load file Y"), follow it for the touched areas.
- Guideline folders they point to, or that exist, such as `agent-guidelines/`, `docs/`, `.github/`, architecture decision records.
- Project skills for the touched area (for example `ai-skills/<name>/SKILL.md`, `.claude/skills/<name>/SKILL.md`), such as translations or migrations.
- Tooling configuration that encodes rules: linters, formatters, static analysis, type checkers, test configuration (`.editorconfig`, `phpcs.xml`, `phpstan.neon`, `eslint.config.*`, `pyproject.toml`, `tsconfig.json`, …).

Where the repository has no written rules for an area, judge by the surrounding code and general good practice, and say so in the finding.

**The Jira story.** Whenever a Jira story is given (a key or link from the user, or a key in the branch name, PR title or description), read it before judging the diff, through the claude.ai Atlassian connector, read-only: `getJiraIssue` with the key or link (summary, description, acceptance criteria), `listJiraIssueComments` (clarifications, and comments headed `Decisions for <KEY>`, which record what the developer decided during the work), and linked Confluence specs with `getConfluenceContent` when the story relies on them. If the review prompt already lists the documented decisions, use those. Then the story is a requirement:

- Behavior that contradicts the story, an acceptance criterion or a documented decision is a finding; cite it.
- An acceptance criterion with no matching change is a finding (missing implementation or test).
- Code that follows a documented decision is not a finding for that reason alone; if the decision itself causes a bug or a risk, report it and cite the decision.
- Changes the story does not cover: mention them as scope questions, not as bugs.
- Name the story (and the decisions comment, if any) in the scope line at the top. Without the connector, review without the story and say so.

## 3. Review priorities

1. Functional bugs and regressions (including security and data-safety issues)
2. Guideline violations
3. Architecture and maintainability issues
4. Code cleanliness and readability
5. Missing tests

Explicitly look for oversized components, mixed responsibilities, duplicated logic, weak abstractions, poor typing, legacy patterns preserved in touched code, and code that works but is becoming harder to maintain.

## 4. Workflow

1. Inspect the full diff and enough surrounding code to understand behavior, ownership, local patterns and existing abstractions.
2. Keep reviewing across all touched files until the meaningful high-signal issues are exhausted; do not stop after the first group of findings.
3. Prefer concrete findings tied to changed code, observable behavior or explicit repository guidelines; name the guideline file a finding rests on.
4. Drop low-signal preferences, speculative concerns and broad rewrites unrelated to the change.
5. Verify every file and line reference against the current diff or touched files before answering.

## 5. Output

Findings first, ordered by severity, in exactly these sections: **Bugs / regressions**, **Guideline / architecture / maintainability**, **Missing tests**. Number findings globally starting at `1`, continuing across sections. Each finding uses this structure, ending with paste-ready review comment wording for the PR/MR:

```markdown
1. [severity] Short finding title
   - Why it matters: ...
   - Reference: path/to/file.ext:123
   - Review comment: ...
```

If a section has no findings, write `No high-signal findings.` under it.

Write the review comments in English unless the user or the repository's conventions ask for another language, and as a human reviewer would: never name yourself or any AI tool or model, and never say or imply that the review was generated or assisted by AI.
