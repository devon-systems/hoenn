---
name: babysit-pr
description: Monitor a GitHub or Tangled pull request through review and CI. Use when the user asks to monitor, watch, or babysit a PR.
---

# Babysit PR

Before starting or restarting a watch, check the live PR state. Stop if the PR is merged or closed. Never write your own polling or `sleep` loop. Run at most one watcher per PR. When an event needs no action, end your turn silently and never post or say "still waiting".

## Waiting

### GitHub

**In T3 Code:** Handle existing checks and comments first, then call T3 Code's built-in `watch_pull_request` (GitHub only) and end your turn. Only the thread that owns the PR watches it (never delegated child tasks). Treat a wake as news, not a merge decision. Always call `unwatch_pull_request` before stopping (ready, blocked, or asking the user). If it reports `"Stopped watching, could not read it"`, check `gh api rate_limit --jq .resources.graphql` and wait for `reset` before watching again.

**Everywhere else:** Use `gh pr checks <pr> --required --watch` for pending required checks. If the repository designates none, inspect `gh pr checks <pr>` and verify the applicable CI jobs. Check reviews and unresolved threads separately before declaring readiness. If only reviews are pending, use the harness's review notifications when available or report what is outstanding.

**Rate limits:** `gh pr create`, `gh pr view`, and `gh pr checks` use GraphQL. When GraphQL is exhausted, use REST: `gh api repos/<owner>/<repo>/pulls/<n>` for PR state and `gh api repos/<owner>/<repo>/commits/<sha>/check-runs` for checks.

### Tangled

Prefer the `tangled` MCP tools when available; otherwise use the `tg` CLI with `--json`.

- **Watch:** Call the `tangled` MCP `watch_pull_request` tool (separate from T3 Code's GitHub watcher; do not use T3 Code's watcher on Tangled). Pass `rkey` (record key plus `repo`, Tangled URL, or `at://` URI), omit `cursor` for the initial snapshot, and pass the returned `cursor` on subsequent bounded batches (`timeout_seconds` up to `60`). For continuous streaming or without MCP, run `tg pr watch <rkey|url|at-uri> [--repo handle/repo] --json` (resume with `--cursor`, or pass `--batch --timeout 20s` for bounded reads). Fetch CI logs separately via `pipeline_logs` or `tg pipeline logs <id> --json`.
- **Inspect and respond:** Check PR state with `view_pull_request` or `tg pr view [key] --comments --checks --json`, and comment with `comment_on_pull_request` or `tg pr comment`.
- **Submit fixes:** Tangled PRs track explicit patch rounds. After pushing revised commits, submit a new round with `update_pull_request` or `tg pr update [key]`.

## Reviews

Check CI on the current head and revisit unresolved threads after each push. Verify every finding against the source before changing code. Fix real bugs in the intended case and CI failures (distinguishing repository failures from infrastructure flakes). Wait for a bot review only when the user or repository requires it.

Keep the PR scoped to the user's goal. Decline unneeded tests, irrelevant edge-case guards, extra compatibility layers, or small optimizations with a written reason and list them as follow-ups. Prefer fixes that delete or narrow code.

When dismissing feedback, reply with a written reason and resolve the thread on GitHub. Use `leaving-pr-comments` for comments posted on the user's behalf.

## Base branch and merging

Rebase only to resolve a conflict, satisfy an enforced branch update requirement, or fix a demonstrated integration problem. Base movement, a behind count, or changes to the same files alone are insufficient. After a necessary rebase, push, submit a new patch round on Tangled, and verify the new head.

If another PR makes this one obsolete, stop watching, report it, and ask before closing unless closure was explicitly authorized.

Confirm on the host that the PR is open, out of draft, mergeable, and free of unresolved review threads. Required checks and approvals must pass on the current head. Unless the user explicitly requested a merge, report readiness and stop. When authorized, recheck the head and these conditions immediately before merging. On Tangled, use `merge_pull_request` or `tg pr merge`.
