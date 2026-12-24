---
name: auto
description: Autonomously complete a task end-to-end, including final merge.
disable-model-invocation: true
user-invocable: true
---

# Auto

Complete the task end-to-end unattended, from current state to a merged PR.

## Permissions and guardrails

- You may commit, push, rebase, and `--force-with-lease` on this task's branch.
- You may run direct proof and tests without asking first (browser, device, app, dev server).
- You may merge the PR once the merge gate passes, using the repository's normal merge method (never `--admin`).
- **Never push directly to the default branch.**

## Steps

1. **Finish the change:** Create a branch if on the default branch. Make the smallest change that solves the goal.
2. **Prove it:** Verify every change directly (repro before/after, repo checks, or running the app for UI/runtime work). Delete temporary repro tests unless they clear the repo's testing bar.
3. **Council review:** Run `council` against the branch diff. Fix verified blocking and worthwhile findings, then re-verify before opening the PR.
4. **Open the PR:** Resolve any conflicts with the default branch, then open the PR with `file-pr`.
5. **Babysit to ready:** Monitor CI and reviews with `babysit-pr`. Prove any fixes before pushing.
6. **Merge:** When the merge gate passes, run the pre-merge check in `babysit-pr` and merge via the repository's normal method (never `--admin`). If a merge queue or auto-merge is used, wait until the forge shows the PR as merged.

## Merge gate

All must be true on the latest commit:

- Proof covers every change in the diff.
- Required checks are green and review bots finished (each finding fixed or dismissed with a reason; ignore bot "needs human review" stamps if confident).
- No human review still requests changes.
- The PR is open, not draft/`WIP:`, up to date with the default branch, and mergeable (`BEHIND` or `DIRTY` means rebase and re-verify).

## WIP on pushback

If the PR is open and the user pushes back in any way (disagrees, asks for changes, or questions the diff), mark it WIP before investigating or editing:

1. If already merged or closed, stop and report immediately. Otherwise convert to draft (`gh pr ready --undo`), prefix the title with `WIP:`, and confirm auto-merge and merge queue are off.
2. Keep draft and `WIP:` while iterating or handing back unresolved. Once fixed and pushed, remove `WIP:`, run `gh pr ready`, and resume `babysit-pr`.

## Handoff and blockers

Report the PR link, merge commit (or PR state if blocked), proof, review outcome, decisions made, and risks. If blocked (cannot prove the change, merge gate cannot pass, ambiguous goal, obsolete PR, or out-of-scope action such as production or data deletion), stop watching the PR and ask the user with the question tool, including the PR link, blocker, and options (recommendation first). Decide everything else yourself and list those calls in the final report.
