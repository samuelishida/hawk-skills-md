---
name: refactor
description: Refactor existing code without changing behavior. Use when the user wants to improve readability, modularity, performance, type safety, or reduce duplication.
---

# Refactor Code

1. **Confirm constraint** (ask if missing): what must NOT change (behavior, API, tests).
2. **Pick ONE dimension:** readability, modularity, performance, type safety, or deduplication. Multi-axis refactors produce unreadable diffs.
3. **Load context:** standards from `.agents/standards/`, common-mistakes from `.agents/common-mistakes/`.
4. **Outline plan:** transformations, order (each step keeps checks passing), what code looks like after, risks.
5. **Execute incrementally:** one step at a time, confirm tests pass between steps; roll back one step if broken.
6. **Verify invariant:** run check command, diff public API — nothing changed externally, zero behavioral differences.

**Rules:** one dimension only; each step leaves tests passing; diff should be "boring" (moves, renames); never mix refactoring and bug fixes.

## Independent review without tmux

Delegation does not require tmux. If a tmux-bound `subagent`/spawn tool is unavailable, use the runtime's background or child-agent mechanism (e.g. `bg_run` with a `pi -p` child, `bg_delegate`, `run_background`, or the runtime's `task` subagent) so the reviewer still runs in a fresh, independent context. Only when no separate-context mechanism exists at all should you review in the main agent, and then state that the review was not independent.
