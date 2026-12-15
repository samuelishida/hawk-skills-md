---
name: implement-plan-audited
description: Execute a plan increment by increment with risk-pattern checks using available search at strategic checkpoints and optional audit-* reviewers. Before execution, the orchestrator annotates the plan with audit checkpoints based on increment sizes (e.g. after a single L, after two M, after a few S). Two modes — `manual` stops between increments for user review, `auto` applies audit fixes and proceeds without interruption (designed for hours of unattended execution). Audit subagents are blind to the plan and the goal, so they evaluate code on its own merits. Use when an approved plan should be executed increment-by-increment with deterministic checks at each checkpoint, including unattended (`mode=auto`) runs.
---

# Implement Plan (Audited)

Same as `implement-plan` plus strategic **audit checkpoints**. Check cumulative diff since previous checkpoint against risk patterns. `audit-*` reviewers gather context (blind to plan/goal). Orchestrator classifies findings, auto-applies fixes (auto) or surfaces for review (manual).

**Modes:** `manual` (default, pauses between increments), `auto` (no gate, unattended; falls back to manual on failure).

**Args:** `mode=manual|auto`, `tier=auto|light|standard|deep`, `plan=<path>`.

**Process:**
1. **Load plan + context:** same as implement-plan; capture check command and git ref.
2. **Annotate checkpoints:** walk increments, mark where accumulated weight ≥4 (S=1, M=2, L=4). Promote final increment if uncovered work remains. Write `**Audit checkpoint:** yes` into plan.
3. **Execution loop:** implement increment → mark done → checkpoint gate (audit cumulative diff, reconcile, one-line audit note) → mode gate (manual pauses, auto continues).
4. **Run checkpoint audit:** inspect cumulative diff; per-checkpoint triage via audit-triage; gatherer review; deterministic review; merge findings.
5. **Reconcile:** auto = apply every FIX, run check (max 3 attempts then fall back to manual); manual = present FIX list, apply approved, run check. Flag plan-overrides; surface behavior-changing FIXes.
6. **Completion:** final checkpoint audit if needed; final check; summarize (increments completed/blocked, checkpoints run, fixes by domain, plan-overrides, unresolved NOTEs, QUESTIONs). Run `/compound`.

**Rules:** audits only at annotated checkpoints; independent reviewers in parallel; triage once per checkpoint; gatherer prompts blind (no plan path/goal); user-authored checkpoint lines respected verbatim; auto mode never silently changes behavior; 3 retries max before manual fallback.

## Independent review without tmux

Delegation does not require tmux. If a tmux-bound `subagent`/spawn tool is unavailable, use the runtime's background or child-agent mechanism (e.g. `bg_run` with a `pi -p` child, `bg_delegate`, `run_background`, or the runtime's `task` subagent) so the reviewer still runs in a fresh, independent context. Only when no separate-context mechanism exists at all should you review in the main agent, and then state that the review was not independent.
