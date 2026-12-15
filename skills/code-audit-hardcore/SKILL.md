---
name: code-audit-hardcore
description: Aggressive cleanup audit. Expands scope to tangibly-relevant code, always cleanup mode, deep tier default. Use when user wants related code cleaned up, not only reviewed.
---

# Code Audit (Hardcore)

Run `code-audit` process with these overrides:

| Aspect | code-audit | hardcore |
|--------|-----------|----------|
| `tier=` default | auto | deep |
| Modes | report/cleanup | always cleanup |
| Scope | user diff | core + tangibly-relevant code |

**Scope expansion rule:** core scope is a starting point. Add tangibly-relevant surrounding code: load-bearing imports, router/middleware/DI/schema/base classes, sibling files, tests.

**Always-improve rule:** across the entire review scope, always choose to improve over leaving as-is. Conventions are not a defense.

**Small-vs-big classifier:** FIX is **big** if it touches >5 files, changes schema/migration/public API/module surface, requires behavior change, or is a redesign. Otherwise **small**. Apply small inline; route big through `/plan-small` or `/plan-large`.

**Rules:** expand to tangibly-relevant only (not whole repo); always improve; promote NOTEs to FIXes when concrete; big fixes through plan skills; hardcore does not implement big fixes inline.

## Independent review without tmux

Delegation does not require tmux. If a tmux-bound `subagent`/spawn tool is unavailable, use the runtime's background or child-agent mechanism (e.g. `bg_run` with a `pi -p` child, `bg_delegate`, `run_background`, or the runtime's `task` subagent) so the reviewer still runs in a fresh, independent context. Only when no separate-context mechanism exists at all should you review in the main agent, and then state that the review was not independent.
