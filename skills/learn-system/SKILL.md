---
name: learn-system
description: Explore and explain how a system, module, or codebase works. Use when onboarding, understanding unfamiliar code, or building a mental model.
---

# Learn How Something Works

**Process:**
1. **Entry point exploration:** what triggers the code, high-level flow (what calls what, in what order), key data structures and transformations, where decisions/branching happen. Delegate when runtime supports it and separate context helps.
2. **Visual mental model:** draw a diagram (mermaid or ASCII) showing components/modules, data flow, external dependencies, error handling boundaries. Save it — visual models compress understanding.
3. **Trace a specific flow:** walk through a concrete scenario step by step — functions called in order, data at each step, interesting parts (complex logic, non-obvious behavior). Start with most common scenario, then edge cases.
4. **Socratic verification:** when the user states their understanding, ask what they got wrong, what's missing, what would surprise them.
5. **Capture the understanding (if asked):** write a brief architecture doc — purpose/scope, key concepts and data flow, common modification points, gotchas and non-obvious behavior.

**Rules:** start broad, go deep on specific areas when asked; always trace at least one concrete scenario; correct misconceptions specifically; use diagrams; write down what you learned — it compounds across sessions.

## Independent review without tmux

Delegation does not require tmux. If a tmux-bound `subagent`/spawn tool is unavailable, use the runtime's background or child-agent mechanism (e.g. `bg_run` with a `pi -p` child, `bg_delegate`, `run_background`, or the runtime's `task` subagent) so the reviewer still runs in a fresh, independent context. Only when no separate-context mechanism exists at all should you review in the main agent, and then state that the review was not independent.
