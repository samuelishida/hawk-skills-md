---
name: compound
description: Close the Plan → Work → Review → Compound loop. After any completed work cycle, extract the learnings deterministically (the three golden questions), write them to .agents/learnings/ as searchable institutional knowledge, and index them so the next plan-* / implement-* cycle reads them as grounding. Invoked directly, or auto-run at the end of implement-plan / implement-plan-audited. Use when a work cycle has just finished and its lessons should be captured, or when the user asks to record learnings or close the loop.
---

# Compound

**When to run:** auto at end of implement-plan/audited; direct after code-audit cleanup, fix-bug, refactor, remove-code, or any session with learnings to capture.

**Three golden questions** (deterministic main path):
1. What was the hardest decision you made here?
2. What alternatives did you reject, and why?
3. What are you least confident about?

**Process:**
1. Answer the three questions concretely (name files, functions, decisions).
2. Write one learning per topic, kebab-case, under `.agents/learnings/<topic>.md`.
3. Append (don't overwrite) if topic exists — learnings accumulate.
4. Update `.agents/learnings/index.yml` with topic→file mapping.
5. Report: one line with topic, file path, most important learning.

**Rules:** three golden questions always run; learnings are concrete not platitudes; always update index.yml; keep short (1 min read).

## Independent review without tmux

Delegation does not require tmux. If a tmux-bound `subagent`/spawn tool is unavailable, use the runtime's background or child-agent mechanism (e.g. `bg_run` with a `pi -p` child, `bg_delegate`, `run_background`, or the runtime's `task` subagent) so the reviewer still runs in a fresh, independent context. Only when no separate-context mechanism exists at all should you review in the main agent, and then state that the review was not independent.
