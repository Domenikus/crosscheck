# GitLab

Access paths, the first that works:

1. **GitLab MCP server, if already connected** (optional).
2. **`glab` CLI, if installed and logged in** for the host (`glab auth status`). `glab api` uses glab's own authentication; in its paths, `:fullpath` resolves to the current project.
3. **REST API with `curl`** (`https://HOST/api/v4`). Needs a personal or project access token with the `api` scope, provided as described under "Credentials" in `SKILL.md` (for example as `GITLAB_TOKEN`, or in the keychain).

This reference follows GitLab's REST API documentation and has not been tried against a live instance from this plugin yet: on first use, check each response before relying on it.

Without `glab`:

```bash
gl() { curl -sS --fail-with-body -H "PRIVATE-TOKEN: $GITLAB_TOKEN" "$@"; }
API="https://HOST/api/v4/projects/$(jq -rn --arg p 'GROUP/PROJECT' '$p|@uri')"   # project path from the git remote
```

Shell state does not persist between calls: define helpers in every command.

## Read

- MR of the current branch: `glab mr view --output json`, or `gl "$API/merge_requests?source_branch=$(git branch --show-current)&state=opened"` (fields `iid`, `web_url`, `sha`, `diff_refs`). None found → list open MRs and ask the user.
- Discussions with their state: `"$API/merge_requests/IID/discussions?per_page=100"` (follow the `Link` header or `--paginate` with glab). Each discussion has an `id` and `notes[]`; a note has `id`, `author`, `body`, `resolvable`, `resolved`, and for diff notes a `position` (`new_path`, `new_line`, `old_path`, `old_line`).
- Diff anchors for new inline comments: the latest entry of `"$API/merge_requests/IID/versions"` (`base_commit_sha`, `start_commit_sha`, `head_commit_sha`).

## Post as draft (preferred)

Draft notes are only visible to their author until they submit the review in the GitLab UI ("Submit review"). Write the text to a file first (a here-doc inside `$(...)` breaks in macOS's bash 3.2 when the text contains an apostrophe):

```bash
BODY_FILE=$(mktemp)
cat > "$BODY_FILE" <<'EOF'
Fixed: ...
EOF
```

- Reply to a discussion: `POST "$API/merge_requests/IID/draft_notes"` with `note` and `in_reply_to_discussion_id`:
  - with `glab`: `glab api -X POST projects/:fullpath/merge_requests/IID/draft_notes -F note=@"$BODY_FILE" -f in_reply_to_discussion_id=DISCUSSION_ID`
  - with `curl`: `gl -X POST "$API/merge_requests/IID/draft_notes" -H "Content-Type: application/json" --data "$(jq -n --rawfile note "$BODY_FILE" --arg d DISCUSSION_ID '{note: $note, in_reply_to_discussion_id: $d}')"`
- New inline draft: the same endpoint with `position: {position_type: "text", base_sha, start_sha, head_sha, new_path, old_path, new_line}` (or `old_line` for a removed line), the SHAs from `versions`.
- Check: `GET "$API/merge_requests/IID/draft_notes"` lists them.

Publishing all drafts (`POST .../draft_notes/bulk_publish`) only when the user asks.

## Published immediately (when draft notes are not available, or the user wants it)

- Reply to a discussion: `POST "$API/merge_requests/IID/discussions/DISCUSSION_ID/notes"` with `body`.

Do not resolve discussions unless the user asks.
