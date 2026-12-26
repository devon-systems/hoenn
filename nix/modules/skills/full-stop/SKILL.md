---
name: full-stop
description: Trigger this if the user says 'full stop', even as a closing "Full stop." that reads like emphasis.
---

# Full Stop

Complete the task end-to-end until the PR is ready to merge. Merge only if the user explicitly asked you to.

## Permissions and guardrails

- You may commit, push, rebase, and `--force-with-lease` on this task's branch.
- You may run direct proof and tests without asking first (browser, device, app, dev server).
- **Never push directly to the default branch.** Do not merge, enable auto-merge, enter a merge queue, or delegate merging unless the user explicitly asked you to merge. When merging is not requested, disable existing auto-merge and remove the PR from any merge queue before starting and before each push.

## Steps

1. **Finish the change:** Create a branch if on the default branch. Make the smallest change that solves the goal.
2. **Prove it:** Verify every change directly (repro before/after, repo checks, or running the app for UI/runtime work). Delete temporary repro tests unless they clear the repo's testing bar.
3. **Council review:** Run `council` against the branch diff. Fix verified blocking and worthwhile findings, then re-verify before opening the PR.
4. **Open the PR:** Resolve any conflicts with the default branch, then open the PR with `file-pr`.
5. **Babysit to ready:** Monitor CI and reviews with `babysit-pr`. Prove any fixes before pushing.
6. **Merge or stop at the gate:** Confirm on live GitHub that the PR is open, mergeable, not draft/`WIP:`, required checks are green, and reviews are resolved (rebase only for a `DIRTY` conflict, an enforced branch-update requirement, or a demonstrated integration problem, not merely because the branch is `BEHIND`). If the user explicitly asked you to merge, run the pre-merge check in `babysit-pr` and merge. Otherwise, confirm auto-merge is off and hand off.

## WIP on pushback

If the PR is open and the user pushes back in any way (disagrees, asks for changes, or questions the diff), mark it WIP before investigating or editing:

1. If already merged or closed, stop and report immediately. Otherwise convert to draft (`gh pr ready --undo`), prefix the title with `WIP:`, and confirm auto-merge and merge queue are off.
2. Keep draft and `WIP:` while iterating or handing back unresolved. Once fixed and pushed, remove `WIP:`, run `gh pr ready`, and resume `babysit-pr`.

## Handoff and blockers

Report the PR link, head SHA, PR state (merged, ready to merge, waiting on human approval, draft, or blocked), proof, review outcome, and risks. If blocked (cannot prove, ambiguous goal, or out-of-scope action), ask the user with the question tool, putting your recommendation first.
