---
name: pr-comments
description: Use when reviewing or answering review comments on a pull or merge request on any platform (GitHub, GitLab, Bitbucket, Azure DevOps, ...) - verifies each comment against the code, drafts replies, and posts them (as pending/draft review comments where the platform supports it) only after the user approves the drafts.
---

# Answering PR / MR Comments

## Purpose

Prepare technically verified replies to review feedback on a pull request (PR) or merge request (MR), and post them only after the user approved them. For GitHub and GitLab nothing beyond `git`, `curl` and `jq` is required: MCP servers and platform CLIs are used when they happen to be there, never assumed. **Bitbucket (and Jira) require the claude.ai Atlassian connector**, with no other access path. Credential values are never seen, printed or stored by you (see "Credentials").

## 1. Find the platform and the access path

1. **Platform:** from `git remote get-url origin` (or the PR URL the user gave): `github.com` or a GitHub Enterprise host → GitHub, `gitlab.*` → GitLab, `bitbucket.org` → Bitbucket Cloud, `dev.azure.com` / `visualstudio.com` → Azure DevOps. Take owner/workspace, repository and host from the same URL.
2. **Access path:**
   - **Bitbucket Cloud: only the claude.ai Atlassian connector** (`mcp__claude_ai_Atlassian_MCP__*`). If it is not available or needs authentication, stop and tell the user to connect "Atlassian" in their claude.ai settings under Connectors, then start a new session. No tokens, REST calls or IDE plugins for Bitbucket.
   - **Other platforms**, the first one that works (none of them is a requirement):
     1. an integration already connected in this session: an MCP server or IDE tool for that platform (e.g. `mcp__github__*`, `mcp__gitlab__*`);
     2. the platform CLI, if installed and logged in: `gh auth status`, `glab auth status`, `az account show`;
     3. the platform's REST/GraphQL API with `curl`, authenticated as described under "Credentials".

     If none works, stop and tell the user what is missing and how to provide credentials.

   Do not start an authorization flow from a non-interactive session.
3. **Load the platform reference** from this skill's folder: `references/github.md`, `references/gitlab.md` or `references/bitbucket.md`. For other platforms follow the same workflow with their API, and find out before drafting whether it can create draft/pending comments.
4. **Jira:** if a comment or the PR refers to a Jira issue and its content matters for the reply, read it only through the Atlassian connector (`getJiraIssue`); never write to Jira (comments, transitions, new issues) unless the user asks.

## Credentials (API access path for GitHub, GitLab and other non-Atlassian platforms)

The token goes from where the user keeps it straight into the request. You never see its value.

- **Sources**, in this order: an environment variable that is already set (check only *whether* it is set: `[ -n "${GITHUB_TOKEN:+x}" ] && echo set`), an entry in `~/.netrc` used through `curl --netrc`, or the macOS keychain read inline inside the request: `-H "Authorization: Bearer $(security find-generic-password -s <service> -w)"`.
- Reference the token only inside the request (`"$VAR"`, `--netrc`, `$(security …)`). Never echo it, never `set -x`, never write it into a file, a command's literal text or a reply, and never `cat` `~/.netrc` or other credential files.
- Never ask the user to paste a token into the chat. If nothing is set up, tell them which kind of token the platform needs (see the reference) and to put it into their keychain, `~/.netrc` or an environment variable of the shell that starts Claude Code, then try again. Sessions started from an IDE often do not see shell-profile variables; the keychain or `~/.netrc` then work more reliably.

## 2. Workflow

1. **Get the PR/MR** of the current branch with its review threads (resolved state, file, line) and the diff anchors. If none is found, list the open PRs/MRs; ask the user to choose when more than one is plausible.
2. **Check the state:** compare the PR's head commit with the local `HEAD`. If they differ, the reviewer saw another state: say so, and judge each comment against the state it was written on.
3. **Assess each unresolved comment** against the current code and the relevant diff. Do not agree automatically: decide whether the comment is correct, already addressed, based on a misunderstanding, or needs a product decision.
4. **Code changes:** if a comment needs a code change, that change is a coding task. Ask the user whether to do it now; if yes, run it through `crosscheck:workflow`. Never reply "fixed" for a change that is not in the code.
5. **Draft replies**, grouped by comment: the comment (author, file:line, link), your verdict, the draft reply, and the intended resolution (code change, explanation, follow-up task, clarification request).
6. **Get approval:** show the drafts and say how they will be posted on this platform: as **pending/draft** (only the user sees them until they submit the review) or **published immediately** (everyone sees them, and notifications go out). Post nothing without the user's explicit approval of the shown drafts.
7. **Post:** create the first reply alone, read it back to check the text arrived complete, then create the rest. Reply directly to the existing thread or discussion. Create a new inline comment only with path, line and line content taken from the diff, never guessed.
8. **Report:** what was created, where, and in which state. Pending/draft comments must still be reviewed and submitted by the user in the platform's UI or the IDE; say so. Give links for published comments.

## Safety Contract

- Never extract, print or reveal tokens, API keys or other credentials; pass them only as described under "Credentials".
- Never post before the user approved the displayed drafts.
- Prefer pending/draft comments where the platform supports them. If it does not, say before the approval that the replies will be published immediately.
- Never claim a pending/draft comment was published or submitted.
- Never submit or publish a pending review, resolve or unresolve threads, approve, or request changes unless the user explicitly asks for that step.
- Never guess repository names, PR/MR IDs, commit hashes, thread/comment IDs, paths, line numbers or line content.
- Never probe a tool that creates comments with test calls: an ignored or wrong argument can still create a comment.
- Stop and explain when authentication fails, the PR/MR is ambiguous, a referenced diff is stale, or the available tools cannot do the requested step.

## Reply Style

- Answer the reviewer in English unless the discussion clearly uses another language.
- State the technical decision first, then the reason and the relevant verification.
- Reference tests or measured evidence when available.
- Keep replies professional and focused; do not include internal reasoning or credentials.
- Write as the developer: never name yourself or any AI tool or model (Claude, Codex, ...), and never say or imply that a reply or a fix was generated, assisted or reviewed by AI. No signature, no robot emoji. Check every draft for this before showing it.
