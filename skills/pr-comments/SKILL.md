---
name: pr-comments
description: Use when reviewing or answering review comments on a pull or merge request on any platform (GitHub, GitLab, Bitbucket, Azure DevOps, ...) - verifies each comment against the code, drafts replies, and posts them (as pending/draft review comments where the platform supports it) only after the user approves the drafts.
---

# Answering PR / MR Comments

Prepare technically verified replies to review feedback on a pull or merge request, and post them only after the user approved the drafts.

## 1. Platform and access

1. **Platform** from `git remote get-url origin` (or the PR URL the user gave): `github.com` or a GitHub Enterprise host → GitHub, `gitlab.*` → GitLab, `bitbucket.org` → Bitbucket Cloud, `dev.azure.com` / `visualstudio.com` → Azure DevOps. Owner or workspace, repository and host come from the same URL.
2. **Access:**
   - **Bitbucket Cloud and Jira: only the claude.ai Atlassian connector** (`mcp__claude_ai_Atlassian_MCP__*`); no tokens, REST calls or IDE plugins. If it is missing or needs authentication, stop and tell the user to connect "Atlassian" in claude.ai settings → Connectors, then start a new session.
   - **Other platforms**, the first that works (none is required): an MCP server for the platform already connected in this session; its CLI if installed and logged in (`gh auth status`, `glab auth status`, `az account show`); its REST/GraphQL API with `curl` and a token as described in `references/credentials.md`. If nothing works, stop and tell the user what is missing.
   - Never start an authorization flow from a non-interactive session.
3. **Load the platform reference** from this skill's folder: `references/github.md`, `references/gitlab.md` or `references/bitbucket.md`. For other platforms follow the same workflow with their API, and find out before drafting whether it can create draft/pending comments.
4. **Jira:** when the PR or a comment refers to a Jira issue that matters for the reply, read it through the connector (`getJiraIssue`).

## 2. Workflow

1. **Get the PR/MR** of the current branch with its review threads (resolved state, file, line) and the diff anchors. If none is found, list the open PRs/MRs; ask the user to choose when more than one is plausible.
2. **Check the state:** compare the PR's head commit with the local `HEAD`. If they differ, say so, and judge each comment against the state it was written on.
3. **Assess each unresolved comment** against the current code and diff. Do not agree automatically: is it correct, already addressed, based on a misunderstanding, or a product decision?
4. **Code changes** a comment needs are a coding task: ask whether to do it now; if yes, run it through `crosscheck:workflow`. Never reply "fixed" for a change that is not in the code.
5. **Draft replies** per comment: the comment (author, file:line, link), your verdict, the draft, and the intended resolution (code change, explanation, follow-up task, clarification request).
6. **Get approval:** show the drafts and say how they will be posted: as **pending/draft** (only the user sees them until they submit the review), preferred where the platform supports it, or **published immediately** (everyone sees them, notifications go out). Post nothing without the user's explicit approval of the shown drafts.
7. **Post** the first reply alone, read it back to check the text arrived complete, then the rest. Reply in the existing thread or discussion; create a new inline comment only with path, line and line content taken from the diff.
8. **Report** what was created, where and in which state. Pending/draft comments still have to be submitted by the user in the platform's UI: never claim they were published. Link published comments.

## Rules

- Never submit or publish a pending review, resolve or unresolve threads, approve, request changes, or write to Jira (comments, transitions, new issues) unless the user asks for that step.
- Never guess repository names, PR/MR IDs, commit hashes, thread or comment IDs, paths, line numbers or line content, and never probe a tool that creates comments with test calls: a wrong or ignored argument can still create a comment.
- Never see, print or store credentials (`references/credentials.md`).
- Stop and explain when authentication fails, the PR/MR is ambiguous, a referenced diff is stale, or the tools cannot do the requested step.

## Reply style

- **Fixed as suggested: reply only `Fixed.`** Add one short sentence only when an explanation is needed: fixed differently than suggested, only partly, or in a place the reviewer would not find.
- Keep every other reply short: the decision first, then the reason in one or two sentences. Mention tests or measurements only when they settle a disagreement.
- Answer in English unless the discussion clearly uses another language.
- Keep replies professional; no internal reasoning, no credentials.
- Write as the developer: never name yourself or any AI tool or model (Claude, Codex, ...), and never say or imply that a reply or fix was generated, assisted or reviewed by AI. No signature, no robot emoji. Check every draft for this before showing it.
