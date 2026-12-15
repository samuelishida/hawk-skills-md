---
name: review-plan
description: Stress-test a plan file before committing to implementation. Catches architectural mistakes, convention violations, and missing dependencies while changes are still cheap. Invoked directly, not routed from coding-process. Use when a plan file exists and you want it stress-tested before implementation starts.
---

# Review a Plan
## Runtime portability

Tool calls, shell syntax, and paths in this skill are examples for runtimes that provide them. Use the current session's available file, search, shell, web, and delegation capabilities. Do not call a named tool that is absent from the active tool list. When a call fails, do not repeat it unchanged; respect the denial's stated scope and use another permitted interface only when that does not evade an action restriction. Delegation does not require tmux: if a tmux-bound `subagent`/spawn tool is unavailable, use the runtime's background or child-agent mechanism instead (e.g. `bg_run` with a `pi -p` child, `bg_delegate`, `run_background`, or the runtime's `task` subagent) so the reviewer still runs in a fresh, independent context. Only when no separate-context mechanism exists at all should you continue in the main agent where the role allows, and then state any loss of independent review. Use available filtering or paging for large results; no fixed tool or path is required.


## Process

1. **Load the plan and its context**: Read the plan file and any sibling files (shape.md, standards.md, references.md). Read the relevant `.agents/standards/` files that apply to the planned work.

2. **Review for technical soundness**:
   - Are the architectural decisions correct given the codebase?
   - Are the dependencies between increments properly ordered?
   - Are there missing increments or gaps in the sequence?
   - Will each increment actually pass CI independently?

3. **Review for convention compliance**:
   - Does the plan follow the project's standards?
   - Are files placed in the right directories?
   - Does the naming follow conventions?
   - Are there patterns in `.agents/common-mistakes/` that the plan risks repeating?

4. **Review for conversation fidelity**: If reviewing a plan produced during an active conversation, check whether all decisions, constraints, and answered questions from the discussion are captured in the plan. A correct plan that doesn't match what was agreed is worse than a slightly imperfect plan that does. Skip this step if reviewing a plan file without conversation context.

5. **Review for implementability**:
   - Is each increment scoped tightly enough to implement in one session?
   - Are the "done criteria" specific and verifiable?
   - Are there ambiguities that will force the implementer to make undocumented decisions?

6. **Summarize findings**:
   - **MUST FIX** — Issues that would cause implementation failure or architectural problems
   - **SHOULD FIX** — Issues that would cause friction or technical debt
   - **CONSIDER** — Suggestions for improvement

## Rules

- Reviewing a plan is 10x cheaper than fixing a bad implementation
- The best time to catch a missing dependency is before any code exists
- Convention compliance in the plan prevents convention violations in the code
- An adversarial reviewer should argue _against_ the plan — not just validate it
- **Bounded output.** Use focused queries and bounded excerpts. Capture large output only through tools available in the runtime; do not require a fixed tool, command, or path. Never paste an unbounded capture when a narrow result answers the question.
