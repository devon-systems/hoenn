---
name: babysit-pr
description: Monitor a GitHub or Tangled pull request through review and CI. Use when the user asks to monitor, watch, or babysit a PR.
---

# Babysit PR

Never write your own polling or `sleep` loop. Run at most one watcher per PR. When an event needs no action, end your turn silently and never post or say "still waiting".

## Waiting

### GitHub

**In T3 Code:** Handle existing checks and comments first, then call T3 Code's built-in `watch_pull_request` (GitHub only) and end your turn. Only the thread that owns the PR watches it (never delegated child tasks). Treat a wake as news, not a merge decision. Always call `unwatch_pull_request` before stopping (ready, blocked, or asking the user). If it reports `"Stopped watching, could not read it"`, check `gh api rate_limit --jq .resources.graphql` and wait for `reset` before watching again.

**Everywhere else:** Run `scripts/pr-wait` from this skill's directory (absolute path):

```bash
pr-wait <pr> [--repo owner/name] [--until ready|green|any-change]
```

`ready` (default) waits for required checks, Greptile or Macroscope review, and no unresolved threads; `green` waits for required checks only; `any-change` exits on the first event. It prints one line per event and exits `0` when ready or merged, `1` when action is needed, and `2` on bad input. Run it with the Monitor tool (`timeout_ms: 3600000`) in Claude Code, or as one long background command elsewhere. Restart it after pushing, handling exit `1`, or resuming; do not start a second watcher if another pid already watches the PR.

**Rate limits:** `gh pr create`, `gh pr view`, and `gh pr checks` use GraphQL. When GraphQL is exhausted, use REST: `gh api repos/<owner>/<repo>/pulls/<n>` for PR state and `gh api repos/<owner>/<repo>/commits/<sha>/check-runs` for checks.

### Tangled

Prefer the `tangled` MCP tools when available; otherwise use the `tg` CLI with `--json`.

- **Watch:** Call the `tangled` MCP `watch_pull_request` tool (separate from T3 Code's GitHub watcher; do not use T3 Code's watcher on Tangled). Pass `rkey` (record key plus `repo`, Tangled URL, or `at://` URI), omit `cursor` for the initial snapshot, and pass the returned `cursor` on subsequent bounded batches (`timeout_seconds` up to `60`). For continuous streaming or without MCP, run `tg pr watch <rkey|url|at-uri> [--repo handle/repo] --json` (resume with `--cursor`, or pass `--batch --timeout 20s` for bounded reads). Fetch CI logs separately via `pipeline_logs` or `tg pipeline logs <id> --json`.
- **Inspect and respond:** Check PR state with `view_pull_request` or `tg pr view [key] --comments --checks --json`, and comment with `comment_on_pull_request` or `tg pr comment`.
- **Submit fixes:** Tangled PRs track explicit patch rounds. After pushing revised commits, submit a new round with `update_pull_request` or `tg pr update [key]`.

## Reviews

Act only on checks and comments newer than the latest push. Verify every finding against the source before changing code. Fix real bugs in the intended case and CI failures (distinguishing repository failures from infrastructure flakes). Advisory bots (such as CodeRabbit or Copilot) do not block merges.

Keep the PR scoped to the user's goal. Decline unneeded tests, irrelevant edge-case guards, extra compatibility layers, or small optimizations with a written reason and list them as follow-ups. Prefer fixes that delete or narrow code.

When dismissing feedback, reply with a written reason and resolve the thread on GitHub. Use `leaving-pr-comments` for comments posted on the user's behalf.

## Base branch and merging

Rebase when `main` or `master` changes require it (`pr-wait` reports `BEHIND`, `DIRTY`, and overlapping base commits; T3 Code's `watch_pull_request` reports conflicts only, so check `BEHIND` yourself). If an overlapping PR makes this one obsolete, stop watching, report it, and ask before closing unless closure was explicitly authorized.

Stop when the merge gate passes on the latest head. Merge only when explicitly requested (on Tangled, use `merge_pull_request` or `tg pr merge`); otherwise report that the PR is ready. Right before merging, run `git fetch` and confirm the PR is not `BEHIND` or `DIRTY` and that no base commits after the last green run touch its files. If they do, rebase, push (and submit a new patch round on Tangled), and wait for green again.
