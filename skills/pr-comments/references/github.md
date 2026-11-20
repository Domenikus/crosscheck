# GitHub

Access paths, the first that works:

1. **GitHub MCP server, if already connected** (optional).
2. **`gh` CLI, if installed and logged in** (`gh auth status`). `gh api` uses gh's own authentication.
3. **API with `curl`** (`https://api.github.com/graphql`, on GitHub Enterprise `https://HOST/api/graphql`). Needs a token, provided as described under "Credentials" in `SKILL.md`: a fine-grained personal access token with "Pull requests: read and write" on the repository (or a classic token with `repo`), as `GH_TOKEN` / `GITHUB_TOKEN`, in `~/.netrc` (`machine api.github.com login <user> password <token>`), or in the keychain.

All reads and writes below are GraphQL. With `gh`: `gh api graphql -F name=value -f query='…'`. Without `gh`, the same query and variables through this helper:

```bash
gql() {  # $1 = query, $2 = variables as JSON
  curl -sS --fail-with-body -H "Authorization: Bearer $GH_TOKEN" -H "Content-Type: application/json" \
    https://api.github.com/graphql --data "$(jq -n --arg q "$1" --argjson v "$2" '{query: $q, variables: $v}')"
}
# ~/.netrc instead of an environment variable: replace the Authorization header with --netrc
```

Shell state does not persist between calls: define helpers in every command.

## Read

- Owner, repository and PR number: from the git remote and `gh pr view --json number,url,id,headRefOid` if `gh` is there; otherwise find the PR of the current branch with
  `repository(owner, name) { pullRequests(headRefName: "<branch>", states: OPEN, first: 5) { nodes { number url id headRefOid } } }`.
- Review threads with their state, plus the general conversation comments:

```graphql
query($owner: String!, $repo: String!, $number: Int!) {
  repository(owner: $owner, name: $repo) {
    pullRequest(number: $number) {
      id headRefOid
      reviewThreads(first: 100) { nodes {
        id isResolved isOutdated path line originalLine diffSide viewerCanReply
        comments(first: 50) { nodes { id author { login } body url createdAt } }
      } }
      comments(first: 100) { nodes { id author { login } body url createdAt } }
      reviews(states: [PENDING], first: 10) { nodes { id author { login } } }
    }
  }
  viewer { login }
}
```

`reviewThreads` are the inline review threads (`isResolved`, `isOutdated` = the code moved on since). `comments` are the general conversation comments; they have no threads. `reviews(states: [PENDING])` with `viewer.login` shows whether the user already has a pending review.

## Post as pending (preferred)

A review created without `event` stays **PENDING**: only the author sees its comments until they submit it ("Finish your review" in the GitHub UI). Each user can have one pending review per PR; reuse it if it exists.

1. Create the pending review if needed:
   `mutation($pr: ID!) { addPullRequestReview(input: {pullRequestId: $pr}) { pullRequestReview { id state } } }`
2. Write each reply text to a file first (a here-doc inside `$(...)` breaks in macOS's bash 3.2 when the text contains an apostrophe):

```bash
BODY_FILE=$(mktemp)
cat > "$BODY_FILE" <<'EOF'
Fixed: ...
EOF
```

3. Reply to a thread inside that review:
   `mutation($review: ID!, $thread: ID!, $body: String!) { addPullRequestReviewThreadReply(input: {pullRequestReviewId: $review, pullRequestReviewThreadId: $thread, body: $body}) { comment { id url state } } }`
   - with `gh`: `gh api graphql -F review=REVIEW_ID -F thread=THREAD_ID -F body=@"$BODY_FILE" -f query='…'`
   - with `curl`: `gql '…' "$(jq -n --arg review REVIEW_ID --arg thread THREAD_ID --rawfile body "$BODY_FILE" '{review: $review, thread: $thread, body: $body}')"`
4. A new inline comment in the pending review: `addPullRequestReviewThread(input: {pullRequestReviewId, path, line, side: RIGHT|LEFT, body})` (multi-line: also `startLine`, `startSide`), with path and line from the PR diff.
5. Check: the returned comment has `state: PENDING`; read the thread again to confirm the text.

The user submits the review in the GitHub UI. Only when they ask you to: `submitPullRequestReview(input: {pullRequestReviewId, event: COMMENT})`.

## Published immediately (only when the user wants it)

- Thread reply: REST `POST /repos/OWNER/REPO/pulls/NUMBER/comments/COMMENT_DATABASE_ID/replies` with `{"body": …}` (`gh api -X POST … -F body=@"$BODY_FILE"`).
- General conversation reply: REST `POST /repos/OWNER/REPO/issues/NUMBER/comments` (`gh pr comment NUMBER --body-file "$BODY_FILE"`); it has no threading, so quote or link the comment you answer.

Do not resolve threads (`resolveReviewThread`) unless the user asks.
