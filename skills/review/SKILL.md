---
name: review
description: Strict senior-engineer review of a branch, pull/merge request, git diff or working-tree changes in any repository. Use when the user asks to review code changes, especially when the review should cover bugs, regressions, the repository's own guidelines, architecture, maintainability, readability and missing tests. Read-only.
---

# Crosscheck Review

Review the changes as a strict senior engineer. Produce a comprehensive review in one response. Do not stop after the first group of findings; keep reviewing until the meaningful issues in the diff are exhausted.

This is a read-only review: do not edit, stage, commit or push anything.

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

The repository's conventions decide what counts as a guideline violation. Before judging the diff, look for them and load only what applies to the touched files:

- Agent and contributor instructions: `CLAUDE.md`, `AGENTS.md`, `CONTRIBUTING.md`, also in the subfolders of touched files. If they contain a routing table or index ("for task X load file Y"), follow it for the touched areas.
- Guideline folders they point to, or that exist, such as `agent-guidelines/`, `docs/`, `.github/`, architecture decision records.
- Project skills for the touched area (for example `ai-skills/<name>/SKILL.md`, `.claude/skills/<name>/SKILL.md`) when the diff touches what they cover, such as translations or migrations.
- Tooling configuration that encodes rules: linters, formatters, static analysis, type checkers, test configuration (`.editorconfig`, `phpcs.xml`, `phpstan.neon`, `eslint.config.*`, `pyproject.toml`, `tsconfig.json`, …).

When the repository has no written rules for an area, judge by the patterns of the surrounding code and general good practice, and say so in the finding.

## 3. Review priorities

Prioritize findings in this order:

1. Functional bugs and regressions (including security and data-safety issues)
2. Guideline violations
3. Architecture and maintainability issues
4. Code cleanliness and readability
5. Missing tests

Explicitly look for:

- Oversized components
- Mixed responsibilities
- Duplicated logic
- Weak abstractions
- Poor typing
- Legacy patterns preserved in touched code
- Repository guideline violations
- Code that works but is becoming harder to maintain

## 4. Workflow

1. Inspect the full diff and enough surrounding code to understand behavior, ownership, local patterns and existing abstractions.
2. Keep reviewing across all touched files until there are no more meaningful high-signal issues.
3. Prefer concrete findings tied to changed code, observable behavior or explicit repository guidelines. When a finding rests on a guideline, name the guideline file.
4. Drop low-signal preferences, speculative concerns and broad rewrites unrelated to the change.
5. Verify every file and line reference against the current diff or touched files before answering.

## 5. Output

Findings first, ordered by severity. Separate findings into exactly these sections:

- Bugs / regressions
- Guideline / architecture / maintainability
- Missing tests

Number findings globally with incrementing numbers starting at `1`, continuing across sections.

Each finding must include:

- Severity
- Why it matters
- File and line reference
- Paste-ready review comment wording for the PR/MR

Use this structure for each finding:

```markdown
1. [severity] Short finding title
   - Why it matters: ...
   - Reference: path/to/file.ext:123
   - Review comment: ...
```

If a section has no findings, write `No high-signal findings.` under that section.

Write the review comments in English unless the user or the repository's conventions ask for another language.

Write the review comments as a human reviewer would: never name yourself or any AI tool or model, and never say or imply that the review was generated or assisted by AI.
