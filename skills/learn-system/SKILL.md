---
name: learn-system
description: Explore and explain how a system, module, or codebase works. Use when the user is onboarding, trying to understand unfamiliar code, or building a mental model.
---

# Learn How Something Works
## Runtime portability

Tool calls, shell syntax, and paths in this skill are examples for runtimes that provide them. Use the current session's available file, search, shell, web, and delegation capabilities. Do not call a named tool that is absent from the active tool list. When a call fails, do not repeat it unchanged; respect the denial's stated scope and use another permitted interface only when that does not evade an action restriction. Delegation does not require tmux: if a tmux-bound `subagent`/spawn tool is unavailable, use the runtime's background or child-agent mechanism instead (e.g. `bg_run` with a `pi -p` child, `bg_delegate`, `run_background`, or the runtime's `task` subagent) so the reviewer still runs in a fresh, independent context. Only when no separate-context mechanism exists at all should you continue in the main agent where the role allows, and then state any loss of independent review. Use available filtering or paging for large results; no fixed tool or path is required.


## Process

1. **Entry point exploration**:
   - What triggers this code to run
   - High-level flow (what calls what, in what order)
   - Key data structures and how they transform
   - Where important decisions/branching happens

   Delegate this exploration when the runtime supports it and separate
   context would help. Otherwise, continue in the main agent.

2. **Visual mental model**: Draw a diagram (mermaid or ASCII) showing:
   - Main components/modules
   - Data flow between them
   - External dependencies (DB, APIs, filesystem)
   - Error handling boundaries

   Save the diagram — visual models compress understanding.

3. **Trace a specific flow**: Walk through a concrete scenario step by step:
   - Which functions are called, in what order
   - What data looks like at each step
   - "Interesting" parts (complex logic, non-obvious behavior)

   Pick the most common scenario first, then trace edge cases.

4. **Socratic verification** (when the user states their understanding):
   - What did they get wrong?
   - What's missing?
   - What would surprise them?

   Telling the AI what you _think_ is true and asking for corrections is dramatically more effective than open-ended questions.

5. **Capture the understanding** (if asked): Write a brief architecture doc:
   - Purpose and scope
   - Key concepts and data flow
   - Common modification points
   - Gotchas and non-obvious behavior

## Rules

- Start broad, go deep on specific areas when asked
- Always trace at least one concrete scenario — abstract explanations don't stick
- When the user states their understanding, correct misconceptions specifically
- Use diagrams to compress understanding
- Write down what you learned — it compounds across sessions
- **Bounded output.** Use focused queries and bounded excerpts. Capture large output only through tools available in the runtime; do not require a fixed tool, command, or path. Never paste an unbounded capture when a narrow result answers the question.
