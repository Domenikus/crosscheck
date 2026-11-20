# Bitbucket Cloud

Bitbucket is accessed **only through the claude.ai Atlassian connector** (tools `mcp__claude_ai_Atlassian_MCP__*`). Do not fall back to API tokens, `curl`, the Bitbucket REST API or IDE plugins.

If the connector is not available in the session, or is listed as needing authentication, stop and tell the user to connect "Atlassian" in their claude.ai settings under Connectors (with access to Bitbucket), then start a new session. It cannot be authorized from a non-interactive session.

Bitbucket Data Center / Server (self-hosted) is not covered by the connector: tell the user that this skill cannot answer comments there.

## Using the connector

The connector's tools are deferred: load them with `ToolSearch` → `select:mcp__claude_ai_Atlassian_MCP__getAccessibleAtlassianResources,mcp__claude_ai_Atlassian_MCP__discover,mcp__claude_ai_Atlassian_MCP__executeRead,mcp__claude_ai_Atlassian_MCP__executeWrite`.

- **cloudId:** call `getAccessibleAtlassianResources` once and take the `cloudId` of the site whose `products` include `bitbucket`. Pass it as a top-level argument of every `executeRead` / `executeWrite` call, next to `name` and `inputs`.
- **Operations** below are Bitbucket operations of the connector. Their inputs were checked with `discover`; if a call fails with an input error, run `discover` for that operation and correct the inputs.
- `workspaceId` and `repoId` come from the git remote (`git@bitbucket.org:<workspace>/<repo>.git` or `https://bitbucket.org/<workspace>/<repo>`).

## Read

1. **PR of the current branch:** `executeRead` `listBitbucketWorkspacePullRequests` with `{workspaceId, sourceBranch: "<git branch --show-current>", state: "OPEN"}`. None found → `listMyBitbucketPullRequests` and ask the user.
2. **PR details:** `executeRead` `getBitbucketRepoPullRequest` with `{workspaceId, repoId, prId}` and `responseFields: ["id", "state", "source", "destination", "links"]`. `source.commit.hash` is the reviewed head (12 characters); compare it with `git rev-parse --short=12 HEAD`.
3. **All comments:** `executeRead` `listBitbucketRepoPullRequestComments` with `{workspaceId, repoId, prId, pagelen: 100, page: N}` and these `responseFields`. Without them the connector leaves out the reply parent, the line and the resolved state, even with `view: "full"`:

   `["values.id", "values.parent", "values.inline", "values.resolution", "values.deleted", "values.pending", "values.content.raw", "values.user.display_name", "values.created_on", "values.links.html.href", "next", "size"]`

   Continue with `page: N + 1` while the response has `next`.
4. **Threads:** a comment with `parent` is a reply. Map every comment to its root (replies can answer replies) and group by root. A thread is resolved when its root has a `resolution`. Skip `deleted` comments. Root comments without `inline` are general PR comments (for example a security-scan summary). `inline.to` is a line in the new file, `inline.from` one in the old file.
5. **Diff** for anchors of new inline comments: `executeRead` `getBitbucketRepoPullRequestDiff` with `{workspaceId, repoId, prId}`.

## Post as pending

`executeWrite` `addBitbucketRepoPullRequestComment` with `pending: true`: a pending comment is only visible to its author until they submit their review in the Bitbucket UI. The connector has no operation to submit a review.

- Reply to a thread: `{workspaceId, repoId, prId, content: "<markdown>", parentCommentId: <comment id>, pending: true}`.
- New inline comment: `{workspaceId, repoId, prId, content, inlinePath: "<file>", inlineToLine: <line in the new file>, pending: true}` (or `inlineFromLine` for a line in the old file; multi-line with `inlineToLineStart` / `inlineFromLineStart`). Path and line come from the diff. Path without line gives a file-level comment.
- `content` is passed as a JSON string, so quotes, backticks and non-ASCII characters need no shell escaping.

Creating pending comments through the connector has not been tried from this plugin yet: create the first reply alone and check the result. `pending` must be `true` (read the comment back with `listBitbucketRepoPullRequestComments` if the response does not show it). If it is `false`, the comment is published: stop, tell the user, and do not post the rest without their go-ahead.

## Never without an explicit request

`resolveBitbucketRepoPullRequestComment`, `reopenBitbucketRepoPullRequestComment`, `updateBitbucketRepoPullRequestComment`, `createBitbucketRepoPullRequestTask`, `approveBitbucketRepoPullRequest`, `requestChangesOnBitbucketRepoPullRequest`, and the destructive `mergeBitbucketRepoPullRequest` / `declineBitbucketRepoPullRequest`.
