# GitHub Review and Polling Loop

Disclosed reference for Step 8 of [`SKILL.md`](SKILL.md): exact GitHub API calls and `jj` workspace updates for posting a review, polling for updates, resolving addressed threads, and approving once no blockers remain.

## 1. Post the review

Use the REST Pull Request Reviews endpoint so the summary and all inline comments land in one atomic review.

- Zero blocking issues: `"event": "APPROVE"`.
- One or more blocking issues: `"event": "COMMENT"` (not `REQUEST_CHANGES`).
- End the review `body` and every inline comment `body` with `\n\nLLM, on behalf of Luke`.
- GitHub rejects inline comments whose lines fall outside a diff hunk.
  Verify every `line` (and optional `start_line`) against `gh pr diff <N>` at `headRefOid`; move any comment that falls outside a hunk into the top-level review `body`.

```bash
gh api repos/<owner>/<repo>/pulls/<N>/reviews --method POST --input - <<'EOF'
{
  "commit_id": "<headRefOid>",
  "event": "COMMENT",
  "body": "<concise summary>\n\nLLM, on behalf of Luke",
  "comments": [
    {
      "path": "path/to/file.rs",
      "start_line": 58,
      "start_side": "RIGHT",
      "line": 60,
      "side": "RIGHT",
      "body": "**issue(blocking):** ...\n\nLLM, on behalf of Luke"
    }
  ]
}
EOF
```

For a single-line comment, omit `start_line` and `start_side`.

## 2. Start the poller (when blockers remain)

Schedule a non-daemon recurring poll with `schedule`:

- `CronExpression`: `"*/3 * * * *"`
- `IsDaemon`: `false`
- `Prompt`: include the PR URL, last reviewed `headRefOid`, and workspace path `/tmp/pr-<N>`.

Stop calling tools after scheduling so the system wakes you when the poller triggers.

## 3. Poll compactly

Keep each poll small by querying only metadata and comment counts (always include `last:` on nested `comments` connections to satisfy GitHub GraphQL pagination):

```bash
gh api graphql -f query='query {
  repository(owner: "<owner>", name: "<repo>") {
    pullRequest(number: <N>) {
      state
      headRefOid
      comments { totalCount }
      reviewThreads(first: 30) {
        nodes {
          id
          isResolved
          path
          line
          comments(last: 5) {
            totalCount
            nodes { author { login } createdAt }
          }
        }
      }
    }
  }
}'
```

- If `state` is `MERGED` or `CLOSED`, cancel the poller with `manage_task` and stop.
- If `headRefOid` is unchanged and no thread `totalCount` increased, leave a one-line status and wait for the next tick.
- When a thread's `totalCount` increases, fetch `body` for only that thread ID (`node(id: "<threadId>") { ... on PullRequestReviewThread { comments(last: 5) { nodes { author { login } createdAt body } } } }`).

## 4. Handle replies and new commits

- **Replies without a new commit:**
  - If the author explicitly defers or declines a `non-blocking` suggestion (e.g., for a follow-up PR), resolve that thread.
  - If the author asks a question or pushes back on a finding, answer concisely on the thread (signed `LLM, on behalf of Luke`) and keep `blocking` threads open until the code changes or you agree it is non-blocking.
- **New `headRefOid`:**
  1. Refresh `/tmp/pr-<N>` cleanly (force-pushes and rebases abandon the old commit, so move `@` explicitly):
     ```bash
     cd /tmp/pr-<N> \
       && jj --no-pager git fetch --remote <origin|pr-N> --branch <headRefName> \
       && jj --no-pager new <newHeadRefOid>
     ```
  2. Read `gh pr diff <N>` (not `jj diff --from <old> --to <new>`, which includes unrelated commits when the author rebased onto `main`) and inspect every newly touched file in full at head.
  3. Load any newly matching companion skills (for example `hegel-review` if the update adds property tests).
  4. Re-run relevant gates and probes on the updated code.
  5. Resolve every open thread whose comment is addressed:
     ```bash
     gh api graphql -f query='mutation {
       resolveReviewThread(input: { threadId: "<threadId>" }) {
         thread { id isResolved }
       }
     }'
     ```
  6. If new comments are needed, post them in a new `COMMENT` review (signed `LLM, on behalf of Luke`).
  7. If zero blocking issues remain, submit an `APPROVE` review on `<newHeadRefOid>` (signed `LLM, on behalf of Luke`), update `/tmp/pr-<N>-review.md`, and cancel the poller with `manage_task`.
