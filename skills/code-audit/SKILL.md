---
name: code-audit
description: Audit code with deterministic risk-pattern checks using available search and inspection capabilities, plus optional audit-* reviewers. Use when reviewing a diff, PR, or specific code. Supports report mode (default, stops for approval) and cleanup mode (auto-fix).
---

# Code Audit

**Modes:**
- **Report** (default): merged FIX/NOTE report, stop. No edits. Wait for approval.
- **Cleanup:** apply every FIX, run project's check command.

**Args:** `mode=report|cleanup`, `tier=auto|light|standard|deep`, `scope=<files|diff|HEAD~N>`.

**Process:**
1. Resolve scope: build file list, capture diff, group by layer.
2. Triage (tier=auto): `audit-triage` picks domains; fallback `standard`.
3. Load shared context: `.agents/standards/`, `.agents/common-mistakes/`, check command.
4. **Deterministic review (main path):** check each domain's signal set. Promote findings to FIX/NOTE/QUESTION.
5. **Context gathering:** optional `audit-*` reviewers (blind to goal/plan).
6. **Merge:** dedupe by `path:line`, classify yourself, surface QUESTIONs immediately.
7. **Verify before FIX:** schema, import patterns, defensive guards, standards conflicts. Unverifiable → NOTE.
8. **Act:** report mode = emit report and stop; cleanup mode = apply FIXes + run check command.

**Deterministic signals:** logic (bare except, unguarded division, off-by-one), security (eval/exec/os.system, SQL interpolation, == on secrets), simplification (nesting >4, duplicated blocks, unused imports), architecture (global mutation, mutable singleton, circular imports).

## Independent review without tmux

Delegation does not require tmux. If a tmux-bound `subagent`/spawn tool is unavailable, use the runtime's background or child-agent mechanism (e.g. `bg_run` with a `pi -p` child, `bg_delegate`, `run_background`, or the runtime's `task` subagent) so the reviewer still runs in a fresh, independent context. Only when no separate-context mechanism exists at all should you review in the main agent, and then state that the review was not independent.
