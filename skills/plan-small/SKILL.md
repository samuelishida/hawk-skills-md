---
name: plan-small
description: Plan a small, single-PR change. Writes a technical plan under .plans/, asks only questions the code cannot answer, surfaces assumptions, reviews the plan before showing. Use when user asks for a plan or design needs review before implementation.
---

# Plan a Small Feature

Small does not mean shallow. Output is a technical plan with concrete signatures, data shapes, verification steps — detailed enough that a fresh-session implementer can execute without re-deriving design decisions.

**Three quality gates:**
1. **Question gate:** asks only what the code can't answer; bundles core assumptions/decisions alongside questions so user can override.
2. **File output:** plan always written to `.plans/<slug>/plan.md`.
3. **Self-improving review:** fresh blind review subagent critiques the plan; skill applies MUST-FIX/SHOULD-FIX findings, then presents improved plan.

**Process:**
1. **Understand intent:** identify WHAT they want, not HOW. Capture explicit and implicit requirements (scale, error tolerance, observability).
2. **Load context:** standards from `.agents/standards/`, common-mistakes from `.agents/common-mistakes/`, learnings from `.agents/learnings/`, project check command (look it up).
3. **Question gate:** generate top 3-6 questions shaping the plan. For each: search code first; if answer in code, record as `Answered from code: … — see <file:line>` and don't ask; otherwise hold for user. Then use runtime's question mechanism once to present remaining questions + core assumptions/decisions (framed as confirmable choices).
4. **Write plan to file:** slug kebab-case ≤4 words; `.plans/<slug>/plan.md`. Structure: Title, Context, Assumptions/decisions, Files to touch (with signatures/shapes/integration/error paths), Edge cases, Verification (run command, tests, manual, done criteria), Standards/common-mistakes referenced, Estimated scope (S/M/L), Open questions (CONSIDER from review).
5. **Review the plan:** use independent reviewer when runtime provides one (`plan-reviewer`); otherwise review in main agent (label non-independent). Provide plan + relevant standards/common-mistakes.
6. **Apply review findings:** apply MUST-FIX/SHOULD-FIX; downgrade conflicting SHOULD-FIX to CONSIDER; append CONSIDER under Open questions.
7. **Present to user:** plan path, short summary, assumptions/decisions from Step 3, CONSIDER items. Do not implement; user decides whether to invoke `/implement-plan` or `/implement-plan-audited`.

**Rules:** always write plan to `.plans/<slug>/plan.md`; never ask a question whose answer is in the code; always surface assumptions/decisions alongside questions; review subagent fresh and blind to `.plans/`; apply MUST-FIX/SHOULD-FIX before showing user; if scope >1 PR, stop and suggest `/plan-large`.

## Independent review without tmux

Delegation does not require tmux. If a tmux-bound `subagent`/spawn tool is unavailable, use the runtime's background or child-agent mechanism (e.g. `bg_run` with a `pi -p` child, `bg_delegate`, `run_background`, or the runtime's `task` subagent) so the reviewer still runs in a fresh, independent context. Only when no separate-context mechanism exists at all should you review in the main agent, and then state that the review was not independent.
