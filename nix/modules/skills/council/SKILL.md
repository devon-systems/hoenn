---
name: council
description: Run a parallel multi-model review, verify findings, and fix vetted issues. Use when asked for a council or multi-model review.
---

# Council

Run independent, read-only reviews in parallel using `quality-code` and `code-simplifier`, verify every finding against the source, fix vetted issues, and re-verify.

## Models

Priority order: **Astra 6.3**, **Sol 6.2**, **Opus 5.5**, **Gemini Neon**.

Launch at least 3 reviewers in parallel, picking from the top of the catalog and falling back down the list if a model is unavailable or fails. Scale up (including multiple copies of the same model) when a large diff or whole repository partitions into more areas.

## Process

1. **Scope and partition:** Default to the current branch diff against its base (or uncommitted changes if on the default branch), or accept a commit range, PR URL (`gh`, `tangled` MCP, or `tg`), named modules, or the whole repository. Run fast deterministic checks (linter, typecheck, narrow tests) once up front if not already green so reviewers skip lint noise. For small diffs, give every reviewer the whole change; for large diffs or whole repos, partition by module, layer, or concern (overlapping on the highest-risk core if warranted).
2. **Review in parallel:** Launch all reviewers concurrently in read-only mode (reviewers never edit files or watch PRs). Have each read surrounding callers and tests, apply `quality-code` and `code-simplifier` (under repository instructions), and return only concrete `file:line` findings (`blocking`, `important`, `suggestion`) with problem, consequence, and smallest fix or simplification.
3. **Verify, fix, and report:** Check every non-trivial finding against the source, drop false positives and tooling-enforced nitpicks, and deduplicate with model attribution (for example `[Astra 6.3, Opus 5.5]`). Fix verified **Blocking** issues and worthwhile **Important** or **Suggestion** improvements directly, then re-run checks (skip edits only if the user explicitly asked for a read-only review). Report using `unslop` and `technical-writing`: one-line roster (with assigned areas if partitioned), what was fixed, any declined suggestions or genuine disagreements, and residual risks.
