---
name: gh-cli
description: "Use `gh` CLI for GitHub repos, issues, PRs, reviews, Actions, and releases. Trigger on any GitHub URL, including `/pull/123`, `/issues/123`, and `#issuecomment-...`."
---

# GitHub `gh` CLI

Use `gh` for all GitHub work. Check `gh <command> --help` instead of guessing flags, and run `gh auth status` only when debugging auth.

- **Prefer dedicated commands.** Use `gh pr`, `gh issue`, `gh repo`, `gh run`, and `gh release` before `gh api`. Use `--json <fields> -q '<jq>'` so commands return only what you need.
- **Target repos explicitly.** Pass `-R OWNER/REPO` outside a known checkout or for a pasted URL. Confirm an inferred repo with `gh repo view --json nameWithOwner -q .nameWithOwner` when ambiguous.
- **Confirm state changes.** Ask before merging, closing, deleting, changing settings or permissions, or resolving and unresolving review threads unless explicitly authorized. Routine reversible actions like comments, replies, and `gh pr checkout` need no extra gate.

## Inline reviews and threads

`gh pr view` omits inline diff comments and thread resolution state, so use `gh api`. Pass typed values and file or stdin bodies with `-F`, such as `-F number=123` or `-F body=@-`, and literal strings with `-f`.

- **REST inline comments.** Read with `gh api --paginate repos/OWNER/REPO/pulls/N/comments`. Reply to a numeric comment ID with `gh api -X POST repos/OWNER/REPO/pulls/N/comments/COMMENT_ID/replies -f body=...`.
- **GraphQL review threads.** Query `repository.pullRequest.reviewThreads(first: 100)` for `id`, `isResolved`, `isOutdated`, `path`, `line`, `pageInfo { hasNextPage endCursor }`, and `comments(first: 100) { nodes { databaseId author { login } body url } }`.
- **GraphQL thread mutations.** Call `addPullRequestReviewThreadReply` with `pullRequestReviewThreadId` and `body`, `resolveReviewThread` or `unresolveReviewThread` with `threadId`, and `addPullRequestReviewThread` for new threads.
