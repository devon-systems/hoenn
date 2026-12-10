---
name: audit-agent-text
description: Audit agent-facing markdown, rules, and skills, move enforceable claims into code, lints, or tests, and run blinded ablation evals on the remaining text. Use only when the user explicitly invokes $audit-agent-text or asks for this skill by name. Do not infer use from an ordinary request to edit docs, rules, or skills.
disable-model-invocation: true
user-invocable: true
---

# Audit agent-facing text

Audit all unstructured agent-facing text in this repository: `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, skills, Cursor rules, and architecture or spec markdown docs. Replace as much prose as possible with executable code, types, lints, and tests, then prove empirically which remaining text earns its context window.

Keep eval harnesses, blinded diff bundles, and temporary worktrees in `mktemp -d`, not in the repository. Do not invent rubric scores, transcript usage, or benchmark results.

## 1. Inventory and classify

List every doc, rule, and skill file with its byte size. Classify each claim into one of three categories:

- **Restates code or types.** Delete it.
- **Mechanically enforceable.** Convert it into a linter, compiler check, typed API, or test, then delete the prose.
- **Irreducible judgment call.** Keep it as a candidate only if it is concise and automated checks cannot catch it.

## 2. Prune and enforce

Move enforceable rules into CI, lints, types, or tests first. Verify that the new checks catch the failure mode, then delete the dead prose. Shrink root instructions to only what automated checks cannot catch.

## 3. Run a blinded ablation eval

Before you keep any remaining instructions or skills, test whether they help:

1. **Pick tasks and rubric.** Choose 1 to 2 representative real tasks from this repository with an objective rubric and automated stress tests.
2. **Pre-register a prune rule.** Set the keep threshold before you run any replicate. For example, drop the larger text set unless its median score beats the smaller set by at least 2 points.
3. **Run isolated replicates.** Run 3 fresh isolated replicates per condition on clean commits that differ only in the text under test:
   - **A.** Full current instructions and skills.
   - **B.** Domain-only instructions.
   - **C.** Minimal root instructions only, with zero skills or extra docs.
4. **Audit transcripts for leaks.** Verify which files each run opened versus which files only sat in the system prompt or went unread.
5. **Grade blinded outputs.** Strip branch names, commit SHAs, condition labels, and notes from the diffs and built artifacts. Grade them with a separate judge model and automated probe tests.

## 4. Report and delete what fails

Report the scorecard across conditions, which docs and skills were never opened, and where extra text helped or hurt.

Delete every instruction, doc, or skill that fails the pre-registered prune rule. Turn recurring failure modes into tests or lints instead of new prose.
