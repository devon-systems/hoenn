---
name: file-pr
description: Use when filing, opening, creating, writing, or revising a pull request.
---

# File PR

Before filing a new PR, check whether a PR already exists for the current branch. Inspect the diff against the base branch, linked issues, and repository instructions to confirm the diff matches the goal. Use only rationale those sources or the user's request support. Do not invent business reasons, impact, or test results. Apply `unslop` and `technical-writing` throughout.

## Template first

Repository instructions take precedence over PR templates, and PR templates take precedence over the fallback defaults below.

Before drafting, check for `pull_request_template.md` or `PULL_REQUEST_TEMPLATE.md` in the root, `docs/`, and `.github/`, plus `.github/PULL_REQUEST_TEMPLATE/`. If templates exist, pick the one that best fits the change, keep its headings, questions, and checklists, and fill placeholders with facts about the change. Remove author guidance only if the template says to. Ask the user only when you cannot infer a choice that materially affects the body.

## Title

PR titles often become commit messages, so match the repository's conventions first. Check documentation and Git history for examples. Otherwise, use Conventional Commit format: `type(scope): concise imperative summary`.

Choose the type for the primary change and the scope for the smallest clear component. Omit the scope if none fits. Explain the concrete outcome rather than the internal mechanism. Prefer 72 characters or fewer, with no final period.

- Good: `perf(server): cut websocket frame size by 70%+ with gzipping`
- Bad: `perf(server): negotiate permessage-deflate on the websocket`

## Fallback description

Use the shortest description that explains the change and its rationale. Omit headings, section labels, test-plan sections, checklists, dividers, generated-by footers, commit lists, diff stats, file inventories, pasted test output, test counts, and validation summaries.

Lead with what changes and why it matters. Stop when a reviewer who has not seen the conversation can understand the problem and the result. Explain behavior before implementation. Mention a file, symbol, or internal mechanism only when it clarifies the change or a tradeoff, and leave details that are already clear in the diff there.

Use bullets only when distinct changes are easier to scan that way. Mention migration limits, required follow-ups, preserved behavior, or a material new test only when they affect how the reviewer should judge the change. Use `how` to explain how things work. Do not repeat the title or recount the work session. Link or close issues this PR completes using the repository's syntax.

Include benchmarks (changes in actual performance and Big O), Mermaid diagrams and other visualizations, and photo or video evidence that proves your work. Showing is more important than telling.

Dense draft:

```md
fix(notifications): clear retry timer on reconnect

The reconnect lifecycle now performs explicit teardown of the prior retry timer before reinitializing notification delivery, preventing overlapping retry scheduling and duplicate notification dispatch across connection transitions. Regression coverage validates notification deduplication while preserving initial connection behavior and retry cadence.
```

Clearer version of the same change:

```md
fix(notifications): clear retry timer on reconnect

After a reconnect, the old retry timer can send the same notification twice. Clear it before starting a new timer.
```

The timer explains the fix. The test and unchanged retry timing do not need a separate report here.

Performance example:

```md
perf(orders): index line items by order ID during export

The order export scans every line item for each order. With `n` orders and `m` line items, the scan runs in `O(n * m)` time and times out on large accounts.

The export now groups line items by order ID in a map before it writes rows. Time complexity drops to `O(n + m)`, and the map adds `O(m)` memory.

With 10,000 orders and 50,000 line items, the export benchmark drops from 14.2 s to 48 ms. Peak heap memory rises from 34 MB to 41 MB.
```

## Filing

Before submitting, check the title, description, quotes, and attachments for secrets and private details. Do not post a follow-up comment after opening the PR unless the user's request calls for one (use `leaving-pr-comments` when a comment is needed). If the user also asked to babysit the PR, continue with `babysit-pr`.

### GitHub

Unless the user asks for a draft, open a real PR so review bots run. If `gh pr create` fails because the GitHub GraphQL rate limit is exhausted, create the PR through REST:

```bash
gh api repos/<owner>/<repo>/pulls -f title=... -f head=... -f base=... -F body=@<file>
```

### Tangled

Prefer the `tangled` MCP tools when available; otherwise use the `tg` CLI with `--json`. Push the source branch (or `jj` bookmark) and fetch the target remote first, because Tangled submits published commits without pushing.

- **Create:** Call `create_pull_request` (`repo`, `working_directory`, `title`, `body`, plus `attachments` for local images up to 1 MB or MP4 videos up to 5 MB) or run `tg pr create --title ... --body-file <file> --json` (pass `--attach` for images or videos, and `--repo`, `--source-repo`, and `--base` for forks).
- **Revise:** Use `edit_pull_request` or `tg pr edit` for title or body edits, and `update_pull_request` or `tg pr update` after pushing new commits to submit a new patch round.
