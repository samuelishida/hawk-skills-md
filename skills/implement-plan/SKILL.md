---
name: implement-plan
description: Execute an approved plan file systematically across increments, respecting dependencies and verifying at each step. Designed for fresh sessions with no prior context. Invoked directly, not routed from coding-process. Use when an approved plan file is ready to execute in a fresh session with no prior context.
---

# Implement a Plan
## Runtime portability

Tool calls, shell syntax, and paths in this skill are examples for runtimes that provide them. Use the current session's available file, search, shell, web, and delegation capabilities. Do not call a named tool that is absent from the active tool list. When a call fails, do not repeat it unchanged; respect the denial's stated scope and use another permitted interface only when that does not evade an action restriction. Delegation does not require tmux: if a tmux-bound `subagent`/spawn tool is unavailable, use the runtime's background or child-agent mechanism instead (e.g. `bg_run` with a `pi -p` child, `bg_delegate`, `run_background`, or the runtime's `task` subagent) so the reviewer still runs in a fresh, independent context. Only when no separate-context mechanism exists at all should you continue in the main agent where the role allows, and then state any loss of independent review. Use available filtering or paging for large results; no fixed tool or path is required.


## Process

1. **Bootstrap context**: This skill is designed for fresh sessions. Load:
   - The plan file (and sibling files like shape.md, standards.md)
   - Relevant standards from `.agents/standards/` (matched from the plan's file paths and domains)
   - Relevant common-mistakes categories from `.agents/common-mistakes/`
   - Relevant learnings from `.agents/learnings/` (read `index.yml`, then the files whose `Reuse` mentions this plan's files/domains)

2. **Build the execution schedule**: Parse the plan's increments. Build a dependency DAG. Identify the "ready set" — increments whose dependencies are all marked `done`. Skip any increments already completed in prior sessions.

3. **Execute increments**: For each ready increment:
   1. Read every file listed in the increment that already exists
   2. Implement following the plan specification, loaded standards, and loaded common-mistakes
   3. Run checks requested by the user or required by project guidance. Capture or filter large output with runtime capabilities. If a check is unavailable or denied, report it and continue independent work without claiming verification.
   4. Self-review against common-mistakes files
   5. Update the plan file: mark the increment as `done`
   6. Recompute the ready set and continue

   **Parallel execution:** When increments are independent and the
   runtime supports delegation, they may run in parallel. Otherwise,
   execute them sequentially. Give each delegated task only the context
   and constraints it needs.

4. **Handle failures**: If an increment fails verification after 3 attempts: stop, report the specific errors, and ask whether to continue with a modified approach, skip, or abort.

5. **Completion**: When all increments are done, run a final check, self-review the full implementation, and summarize: increments completed, files created/modified, standards followed, remaining manual verification needed.

6. **Compound**: Run `/compound` to close the loop — answer the three golden questions and write the learnings to `.agents/learnings/` so the next plan starts smarter. This is the return arrow; skip it and the next cycle re-derives the same lessons.

## Rules

- A fresh session without context produces wrong code. Loading standards and common-mistakes is non-negotiable.
- Never implement ahead of dependencies — the DAG exists for a reason
- Verify before marking done when checks are available and authorized. If a check is blocked, record the result as unverified.
- Update the plan file after every increment — the plan is the source of truth across sessions
- Delegated prompts must include the context needed for that task. Do not assume a specific agent API or shared history.
- Do not modify the plan's design — if the plan is wrong, stop and tell the user
- **Bounded output.** Use focused queries and bounded excerpts. Capture large output only through tools available in the runtime; do not require a fixed tool, command, or path. Never paste an unbounded capture when a narrow result answers the question.
