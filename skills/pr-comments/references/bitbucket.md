# Bitbucket Cloud

Access paths, the first that works:

1. **IDE plugin tools, if already connected** (optional): the IDEA plugin "Bitbucket Integration Pro" (section at the end). No credentials needed.
2. **REST API** `https://api.bitbucket.org/2.0` with `curl` and `jq`. Needs a token (see "Credentials").

Bitbucket Data Center / Server (self-hosted) has a different API (`/rest/api/1.0/projects/{project}/repos/{repo}/pull-requests/...`); use its documentation with the same workflow and check whether it can create pending comments before drafting.

## Credentials

One of these, provided as described under "Credentials" in `SKILL.md` (never seen or printed by you):

- **Atlassian API token** with the Bitbucket scopes `read:pullrequest:bitbucket` and `write:pullrequest:bitbucket`, used with the Atlassian account email as basic auth: `-u "$BITBUCKET_EMAIL:$BITBUCKET_API_TOKEN"`, or a `~/.netrc` entry `machine api.bitbucket.org login <email> password <token>` with `--netrc`.
- **Repository or workspace access token** with pull request read/write: `-H "Authorization: Bearer $BITBUCKET_ACCESS_TOKEN"`.

App passwords are being phased out by Atlassian; prefer API tokens. Reading a public repository works without credentials.

A helper for the commands below (pick the auth line that matches what the user set up):

```bash
bb() { curl -sS --fail-with-body --netrc "$@"; }                                    # ~/.netrc
# bb() { curl -sS --fail-with-body -u "$BITBUCKET_EMAIL:$BITBUCKET_API_TOKEN" "$@"; }  # env vars
API="https://api.bitbucket.org/2.0/repositories/WORKSPACE/REPO"   # from the git remote
```

Shell state does not persist between calls: define `bb` and `API` in every command.

## Read

- PR of the current branch (BBQL filter on the source branch):
  `bb -G "$API/pullrequests" --data-urlencode "q=source.branch.name=\"$(git branch --show-current)\"" --data-urlencode "state=OPEN" --data-urlencode "fields=values.id,values.title,values.source.commit.hash,values.destination.commit.hash,values.links.html.href"`
  None found → list `"$API/pullrequests?state=OPEN"` and ask the user.
- `source.commit.hash` is the reviewed head (short hash); compare it with `git rev-parse --short=12 HEAD`.
- All comments, all pages (`next` holds the next page URL):

```bash
U="$API/pullrequests/PR_ID/comments?pagelen=100"; F=$(mktemp)
while [ -n "$U" ]; do P=$(bb "$U"); jq -c '.values[]' <<<"$P" >> "$F"; U=$(jq -r '.next // empty' <<<"$P"); done
```

- Group into threads (replies can answer replies, so each comment is mapped to its root), keep the unresolved ones:

```bash
jq -s '
  (map({key: (.id|tostring), value: .}) | from_entries) as $m
  | def root: if .parent == null then .id else ($m[(.parent.id|tostring)] // {id: .parent.id, parent: null} | root) end;
  map(select(.deleted != true) + {thread: root}) | group_by(.thread)
  | map(sort_by(.id) | {thread: .[0].id, path: .[0].inline.path,
        line: (.[0].inline.to // .[0].inline.from), side: (if .[0].inline.to then "new" elif .[0].inline.from then "old" else null end),
        resolved: (.[0].resolution != null), url: .[0].links.html.href,
        comments: map({id, by: .user.display_name, pending, raw: .content.raw})})
  | map(select(.resolved | not))' "$F"
```

  Threads without `path` are general PR comments (for example a bot summary). `inline.to` is a line in the new file, `inline.from` one in the old file.
- Diff for anchors of new inline comments: `bb -L "$API/pullrequests/PR_ID/diff"`.

## Post as pending

PR comments have a `pending` flag: a pending comment is only visible to its author until they submit their review in the Bitbucket UI. There is no API call to submit. The flag is documented in Bitbucket's API schema but has not been tried from this plugin yet: create the first reply alone and check the response before sending more.

Reply to a thread (`parent.id` = the thread's root comment or the comment you answer):

```bash
BODY_FILE=$(mktemp)
cat > "$BODY_FILE" <<'EOF'
Fixed: ...
EOF
bb -X POST "$API/pullrequests/PR_ID/comments" -H "Content-Type: application/json" \
  --data "$(jq -n --rawfile raw "$BODY_FILE" --argjson parent PARENT_ID '{content: {raw: $raw}, parent: {id: $parent}, pending: true}')" \
  | jq '{id, pending, url: .links.html.href}'
rm -f "$BODY_FILE"
```

The text goes through a file on purpose: a here-doc inside `$(...)` breaks in macOS's bash 3.2 when the text contains an apostrophe.

New inline comment: the same request with `inline: {path: "<file>", to: <line in the new file>}` (or `from: <line in the old file>`) instead of `parent`, path and line taken from the diff.

Check the response: `pending` must be `true`. If it is `false`, the comment is published: stop, tell the user, and do not post the rest without their go-ahead.

Do not resolve comments (`.../comments/{id}/resolve`) unless the user asks.

## Optional: IDEA plugin "Bitbucket Integration Pro"

Use it only if its tools are already available in the session. It uses the plugin's own authentication; never read, request, log or expose its API key.

Reaching the tools:

1. **Direct MCP tools** `mcp__idea__bitbucket_*`: only if the `idea` MCP server is connected in the session. In non-interactive sessions it is often listed as "requires authentication" and its tools are missing; do not try to authorize it from there.
2. **JetBrains IDE executor** (IDE agent sessions, e.g. JetBrains AIR): load it with `ToolSearch` → `select:mcp__jetbrains_air_ide__execute_tool`, then call the plugin tools by their short name inside `command`:

| Purpose | `command` |
|---|---|
| List open PRs (own and to review) | `bitbucket_list_my_pull_requests` |
| PR of the current branch, summary only | `bitbucket_get_pull_request` |
| PR with comments | `bitbucket_get_pull_request --include ["discussions"]` |
| PR with comments and diff anchors | `bitbucket_get_pull_request --include ["discussions","changes"]` |

Argument syntax: `--name value`; list parameters must be JSON arrays (`--include discussions` fails with "expects a JSON array"). Unknown flags such as `--discussions true` are ignored silently and return only the summary, so check that the response really contains `discussions` before concluding there are no comments. Without a PR ID, `bitbucket_get_pull_request` resolves the PR of the current branch. The Claude Code permission check may block the executor call; then ask the user to allow it (permission rule for `mcp__jetbrains_air_ide__execute_tool`) or switch to the REST API.

The response gives `summary.id`, `summary.repository` (`<workspace>/<repo>`), `summary.srcCommitHash` / `dstCommitHash`, and per discussion `comment.id`, `filePath`, `lineRange` or `fromLineRange`, and `resolved`.

`bitbucket_add_comment` creates comments **only as pending**; they are submitted in the IDE. Arguments:

| Argument | Value |
|---|---|
| `--repository` | `summary.repository` |
| `--pullRequestId` | `summary.id` |
| `--pullRequestSrcCommitHash` / `--pullRequestDstCommitHash` | `summary.srcCommitHash` / `summary.dstCommitHash` |
| `--parentCommentId` | `comment.id` of the discussion, for a direct reply (no path/line arguments needed) |
| `--text` | Markdown text in double quotes; backticks, single quotes and non-ASCII characters arrive intact. Avoid double quotes inside the text and keep it on one line |
| `--oldPath` / `--newPath`, `--line`, `--side` (`new`/`old`), `--lineContent`, `--endLine` | Only for a new inline comment; `lineContent` must match the line exactly |
| `--srcCommitHash` / `--dstCommitHash` | Optional, to scope the comment to a range from the `changes` section |

Example: `bitbucket_add_comment --repository <workspace>/<repo> --pullRequestId <id> --pullRequestSrcCommitHash <src> --pullRequestDstCommitHash <dst> --parentCommentId <comment id> --text "Fixed: ..."`. It returns `{"id": "..."}`; `bitbucket_get_pull_request --include ["discussions"]` then lists the reply with `"pending": true`.
