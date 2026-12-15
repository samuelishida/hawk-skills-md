---
name: plan-large
description: Plan a large feature spanning multiple PRs or requiring architectural decisions. Writes a technical, increment-by-increment plan under `.plans/`, checks code before asking questions, validates plan structure, and reviews it before presenting. Use when the user describes multi-day work, cross-system changes, or sequencing dependencies.
---

# Plan a Large Feature

A large plan is a DAG of increments (each the size of a `plan-small` plan). Output is a `.plans/<slug>/` directory with `plan.md` technical enough that a fresh-session implementer can execute any increment without re-deriving design decisions.

**Quality gates:**
1. **Question gate:** search code first, then ask only what code can't answer. Surface core architectural assumptions/decisions alongside questions.
2. **File output:** `.plans/<slug>/plan.md` is mandatory. Sibling files optional.
3. **Self-improving review:** deterministic structural checks (main path) own findings; `plan-reviewer` subagent gathers extra context. Findings applied before presenting.

**Process:**
1. **Gather the design:** problem, for whom, high-level approach, constraints (stack/timeline/team/deploy), open questions.
2. **Load context:** standards from `.agents/standards/`, common-mistakes from `.agents/common-mistakes/`, learnings from `.agents/learnings/`, project check command.
3. **Question gate:** generate questions shaping architecture/increment order/integration; search code first for each; record answered-from-code; surface remaining questions + core architectural assumptions/decisions for user confirmation.
4. **Adversarial pre-write:** top 5 risks/failure modes, one alternative architecture with strongest argument, gaps (migrations/backwards compat/observability/rollback/data backfill/feature flags/deprecations), what to prototype first.
5. **Decompose into ordered increments:** each increment = single PR passing CI independently, moves feature forward, explicit dependencies/unblocks, observable done criteria, estimated S/M/L, concrete file specs for non-trivial.
6. **Write plan to file:** slug kebab-case ≤4 words; `.plans/<slug>/{plan.md,shape.md,standards.md,references.md,visuals/}`. `plan.md` structure: Title, Context, Architectural decisions, Assumptions/answers from code, Risks accepted, Increment DAG, Increments (with files to touch, edge cases, verification), Cross-cutting verification, Standards/common-mistakes referenced, Open questions, Out of scope.
7. **Deterministic review:** check structural requirements (DAG↔sections, dependency exists, unblocks exists, no forward deps, estimate tagged, done criteria, verification, edge cases, assumption sourced, out of scope, cross-cutting). Promote to MUST-FIX/SHOULD-FIX/CONSIDER.
8. **Optional independent review:** `plan-reviewer` brief via delegation; otherwise review in main agent (label non-independent).
9. **Apply review findings:** apply MUST-FIX/SHOULD-FIX; CONSIDER → Open questions; keep DAG and increments consistent.
10. **Present to user:** plan directory path, short summary, increment DAG, architectural decisions/assumptions, CONSIDER items. Do not implement; suggest `/implement-plan` or `/implement-plan-audited mode=auto`.

**Rules:** plan directory mandatory; question gate first (never ask what code answers); surface architectural assumptions alongside questions; deterministic structural checks always run; gatherer blind to `.plans/`; apply MUST-FIX/SHOULD-FIX before presenting; DAG and increments must stay consistent; resist building everything at once.

## Independent review without tmux

Delegation does not require tmux. If a tmux-bound `subagent`/spawn tool is unavailable, use the runtime's background or child-agent mechanism (e.g. `bg_run` with a `pi -p` child, `bg_delegate`, `run_background`, or the runtime's `task` subagent) so the reviewer still runs in a fresh, independent context. Only when no separate-context mechanism exists at all should you review in the main agent, and then state that the review was not independent.
