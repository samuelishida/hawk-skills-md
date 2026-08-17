---
name: review-plan
description: Stress-test a plan file before committing to implementation. Catches architectural mistakes, convention violations, and missing dependencies while changes are still cheap. Invoked directly, not routed from coding-process.
---

# Review a Plan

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
- **Big-output discipline.** Heavy command output (project check, full `git diff`, repo-wide search, long log, large fetch) goes to `/tmp/hawk-<skill>-<step>.log`, then `rg -n '<pattern>' /tmp/hawk-<skill>-<step>.log | head -50` extracts what you need. `Read` the file only with `offset`/`limit`. See README → Big-output discipline.




## Calling models via Ollama

When a task requires calling a model via Ollama, follow these rules:

- **Thinking models emit a `thinking` block before the answer.** With too small a `num_predict` they return an **empty** `content`; with no cap they can **run away** (a 124K-token loop was observed). Always set `num_predict` explicitly in the request.
- **Always send `"num_predict"`** (e.g. 2048, or a value appropriate to the task) in the `/api/chat` `options`. This is the single most important fix — it prevents both empty responses and runaway loops.
- **Recommended options:** `temperature: 0.7`, `top_p: 0.9`, `num_batch: 512`, `repeat_penalty: 1.1`, `repeat_last_n: 64`.
- **Check the response:** if `message.content` is empty but `message.thinking` is long, the budget was too small — retry with a larger `num_predict`. If output is huge or repetitive, the cap was missing — retry with `num_predict` set.
- **Low-bit quants** (2-bit) can crash on nested-object tool schemas — prefer a 4-bit tag for tool calling.
