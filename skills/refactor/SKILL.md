---
name: refactor
description: Refactor existing code without changing behavior. Use when the user wants to improve readability, modularity, performance, type safety, or reduce duplication.
---

# Refactor Code
## Runtime portability

Tool calls, shell syntax, and paths in this skill are examples for runtimes that provide them. Use the current session's available file, search, shell, web, and delegation capabilities. Do not call a named tool that is absent from the active tool list. When a call fails, do not repeat it unchanged; respect the denial's stated scope and use another permitted interface only when that does not evade an action restriction. Delegation does not require tmux: if a tmux-bound `subagent`/spawn tool is unavailable, use the runtime's background or child-agent mechanism instead (e.g. `bg_run` with a `pi -p` child, `bg_delegate`, `run_background`, or the runtime's `task` subagent) so the reviewer still runs in a fresh, independent context. Only when no separate-context mechanism exists at all should you continue in the main agent where the role allows, and then state any loss of independent review. Use available filtering or paging for large results; no fixed tool or path is required.


## Process

1. **Confirm the constraint** (ask if not provided):
   - Invariant: what must NOT change (behavior, API, tests passing)
   - Dimension (pick ONE):
     - Readability (clearer naming, simpler control flow)
     - Modularity (break apart, extract, separate concerns)
     - Performance (reduce allocations, optimize hot paths)
     - Type safety (tighten types, eliminate `any`, add guards)
     - Deduplication (consolidate repeated patterns)
   - Context: why this refactor, what pain it solves

   Always pick ONE dimension. Multi-axis refactors produce unreadable diffs and are impossible to review.

2. **Load context**:
   - Read relevant standards from `.agents/standards/`
   - Read relevant common-mistakes from `.agents/common-mistakes/`

3. **Outline the plan**:
   - Specific transformations to apply
   - Order (each step leaves the check command passing)
   - What the code will look like after (brief description, not full code)
   - Risks or tricky parts

4. **Execute incrementally**: One step at a time. Confirm tests pass between steps. If something breaks, roll back one step, not the whole refactor.

5. **Verify the invariant**:
   - Run the project's check command
   - Diff the public API/interface — confirm nothing changed externally
   - List any behavioral differences (there should be zero)

## Rules

- ALWAYS constrain to ONE dimension. Multi-axis refactors produce unreadable diffs.
- Each step must leave tests passing
- A refactor diff should be "boring" — moves, renames, restructures. No logic changes.
- If you discover a bug during refactoring, note it for a separate fix PR. Never mix refactoring and bug fixes.
- Check `.agents/common-mistakes/` for relevant patterns before and after
- **Bounded output.** Use focused queries and bounded excerpts. Capture large output only through tools available in the runtime; do not require a fixed tool, command, or path. Never paste an unbounded capture when a narrow result answers the question.
