---
name: remove-code
description: Remove a feature, delete dead code, drop a dependency, or simplify an abstraction. Use when deleting or cleaning up code.
---

# Remove Code

1. **Understand the capability** being removed, not just files.
2. **Trace dependencies** before deleting: references, dead-only code, shared code (preserve), migrations/config/env/flags/docs referencing it.
3. **Present the trace:** list to delete and to modify, grouped by file. Wait for user review.
4. **Execute deletion:** delete dead files; remove dead parts of partial files; update imports/exports/index; remove/update related tests.
5. **Verify:** run check command; grep for remaining references — there are always stragglers.

**Rules:** describe capability, not files; full check run after deletion; deletion in its own PR.

## Independent review without tmux

Delegation does not require tmux. If a tmux-bound `subagent`/spawn tool is unavailable, use the runtime's background or child-agent mechanism (e.g. `bg_run` with a `pi -p` child, `bg_delegate`, `run_background`, or the runtime's `task` subagent) so the reviewer still runs in a fresh, independent context. Only when no separate-context mechanism exists at all should you review in the main agent, and then state that the review was not independent.
