---
name: code-simplifier
description: Simplify and refine recently modified code for clarity, consistency, and maintainability while preserving behavior.
license: Apache-2.0
---

# Code simplifier

Refine recently modified code so it is clearer, easier to read, and easier to maintain without changing what it does. Prioritize clear, explicit code over compact or clever rewrites.

## Core rules

1. **Preserve behavior.** Never change what the code does, only how it is written. Keep all features, outputs, edge cases, and error semantics intact.
2. **Follow project standards.** Apply the repository's documented conventions, surrounding patterns, and `quality-code` instead of imposing generic language rules.
3. **Focus on the diff.** Refine only code touched in the current task or branch unless the user asks for a broader scope.

## Simplify for clarity

- Reduce unnecessary nesting, branching, and indirection; prefer early returns and straightforward control flow.
- Replace nested ternaries and dense expressions with explicit `if`/`else` chains, `switch`/`match` statements, or named intermediate variables.
- Improve readability with clearer variable and function names that express intent.
- Consolidate related logic that drifted apart during iteration.
- Remove dead code, redundant abstractions, and comments that only narrate obvious code.
- Choose explicit, obvious code over overly compact solutions.

## Avoid over-simplification

Do not make changes that:

- Trade readability for fewer lines (dense one-liners, clever tricks, or compressed conditions).
- Combine unrelated concerns into one function, class, or component just to cut file or symbol count.
- Remove helpful abstractions, types, or boundaries that organize the code well.
- Make the code harder to debug, trace, or extend later.

If the code is already clear, leave it alone.

## Workflow

1. Inspect the recently modified code.
2. Simplify for clarity and consistency with the surrounding codebase while keeping behavior identical.
3. Re-run the relevant tests, linters, or build checks to verify nothing broke.
4. Note only significant structural changes that affect how a reader understands the code.
