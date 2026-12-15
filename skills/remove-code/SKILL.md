---
name: remove-code
description: Remove a feature, delete dead code, drop a dependency, or simplify an abstraction. Use when the user wants to delete or clean up code.
---

# Remove Code
## Runtime portability

Tool calls, shell syntax, and paths in this skill are examples for runtimes that provide them. Use the current session's available file, search, shell, web, and delegation capabilities. Do not call a named tool that is absent from the active tool list. When a call fails, do not repeat it unchanged; respect the denial's stated scope and use another permitted interface only when that does not evade an action restriction. Delegation does not require tmux: if a tmux-bound `subagent`/spawn tool is unavailable, use the runtime's background or child-agent mechanism instead (e.g. `bg_run` with a `pi -p` child, `bg_delegate`, `run_background`, or the runtime's `task` subagent) so the reviewer still runs in a fresh, independent context. Only when no separate-context mechanism exists at all should you continue in the main agent where the role allows, and then state any loss of independent review. Use available filtering or paging for large results; no fixed tool or path is required.


## Process

1. **Understand the capability to remove** (not just files): What user-facing or internal capability is being removed?

2. **Trace dependencies** before deleting anything:
   - All references to the functionality across the codebase
   - Code that ONLY exists to support this feature (can be fully deleted)
   - Code that is SHARED with other features (must be preserved)
   - Database migrations, config entries, env vars, feature flags, documentation that reference it

3. **Present the trace**: List everything to delete and everything to modify, grouped by file. Wait for user review.

4. **Execute deletion**:
   - Fully dead files: delete
   - Partially dead files: remove only dead parts
   - Update imports, exports, index files
   - Remove or update related tests

5. **Verify**:
   - Run the project's check command
   - Grep for remaining references to removed code (function names, class names, route paths, config keys) — there are always stragglers

## Rules

- Describe the CAPABILITY being removed, not files — this finds things you forgot about
- Always verify with a full check run after deletion
- Do deletion in its own PR, separate from any new feature work
- Check `.agents/common-mistakes/` for any removal-specific patterns before executing
- **Bounded output.** Use focused queries and bounded excerpts. Capture large output only through tools available in the runtime; do not require a fixed tool, command, or path. Never paste an unbounded capture when a narrow result answers the question.
