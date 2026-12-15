---
name: implement-plan
description: Execute an approved plan file systematically across increments, respecting dependencies and verifying at each step. Designed for fresh sessions with no prior context. Invoked directly, not routed from coding-process. Use when an approved plan file is ready to execute in a fresh session with no prior context.
---

# Implement a Plan

**Process:**
1. **Bootstrap context:** load plan file + siblings, standards from `.agents/standards/`, common-mistakes from `.agents/common-mistakes/`, learnings from `.agents/learnings/`.
2. **Build execution schedule:** parse increments, build dependency DAG, identify ready set (dependencies done), skip already-completed.
3. **Execute increments:** for each ready increment — read existing files, implement per plan/standards/common-mistakes, run checks, self-review against common-mistakes, mark increment done, recompute ready set. Independent increments may run in parallel.
4. **Handle failures:** if increment fails verification after 3 attempts, stop, report errors, ask whether to continue/modify/skip/abort.
5. **Completion:** final check, self-review full implementation, summarize (increments completed, files created/modified, standards followed, remaining verification).
6. **Compound:** run `/compound` to close the loop (three golden questions → `.agents/learnings/`).

**Rules:** fresh session without context produces wrong code (loading standards is non-negotiable); never implement ahead of dependencies; verify before marking done; update plan file after every increment; delegated prompts include needed context; don't modify plan's design (stop and tell user if wrong).

## Independent review without tmux

Delegation does not require tmux. If a tmux-bound `subagent`/spawn tool is unavailable, use the runtime's background or child-agent mechanism (e.g. `bg_run` with a `pi -p` child, `bg_delegate`, `run_background`, or the runtime's `task` subagent) so the reviewer still runs in a fresh, independent context. Only when no separate-context mechanism exists at all should you review in the main agent, and then state that the review was not independent.
