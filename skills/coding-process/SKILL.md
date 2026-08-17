---
name: coding-process
description: Entry point for all work. Identifies your task type and routes to the right workflow skill. Start here when beginning any task.
---

# Coding Process

This is the entry point for all work. It identifies the task type and routes to the appropriate workflow.

## Process

1. **Load context**:
   - Read relevant standards from `.agents/standards/` (check `index.yml` first)
   - Read relevant common-mistakes from `.agents/common-mistakes/` (check `index.yml` first)
   - Check `.plans/` for any existing plan files related to the current work

2. **Identify the task type** from the user's description:

   | Task Type | Route To | Trigger |
   |-----------|----------|---------|
   | Small feature / endpoint / component / config | `/plan-small` | Self-contained, fits in one PR |
   | Large feature / multi-system / architectural | `/plan-large` | Multi-day, multiple PRs, sequencing dependencies |
   | Delete feature / remove dead code / drop dependency | `/remove-code` | Removing capability |
   | Bug fix / error / crash / wrong behavior | `/fix-bug` | Something is broken |
   | Code review / audit / PR review | `/code-audit` | Reviewing code quality |
   | Aggressive cleanup of changes + tangibly-related code | `/code-audit-hardcore` | Same scope as code-audit, always-improve posture across related code (setup, wiring, siblings); big refactors route through plan skills |
   | Large PR review (30+ files) | `/review-large-pr` | PR too large for single audit |
   | Refactor / improve without behavior change | `/refactor` | Improving existing code |
   | Understand / explore / onboard | `/learn-system` | Building mental models |

3. **Route to the appropriate skill** and follow its process.

## Rules

- Always load standards and common-mistakes before starting any workflow
- If the task type is ambiguous, ask the user to clarify
- `review-plan` (Workflow 8) and `implement-plan` (Workflow 9) are invoked directly when needed — they are not routed from here
- If a plan file exists in `.plans/`, reference it and resume from where the last session left off
- **Big-output discipline.** Heavy command output (project check, full `git diff`, repo-wide search, long log, large fetch) goes to `/tmp/hawk-<skill>-<step>.log`, then `rg -n '<pattern>' /tmp/hawk-<skill>-<step>.log | head -50` extracts what you need. `Read` the file only with `offset`/`limit`. See README → Big-output discipline.




## Calling models via Ollama

When a task requires calling a model via Ollama, follow these rules:

- **Thinking models emit a `thinking` block before the answer.** With too small a `num_predict` they return an **empty** `content`; with no cap they can **run away** (a 124K-token loop was observed). Always set `num_predict` explicitly in the request.
- **Always send `"num_predict"`** (e.g. 2048, or a value appropriate to the task) in the `/api/chat` `options`. This is the single most important fix — it prevents both empty responses and runaway loops.
- **Recommended options:** `temperature: 0.7`, `top_p: 0.9`, `num_batch: 512`, `repeat_penalty: 1.1`, `repeat_last_n: 64`.
- **Check the response:** if `message.content` is empty but `message.thinking` is long, the budget was too small — retry with a larger `num_predict`. If output is huge or repetitive, the cap was missing — retry with `num_predict` set.
- **Low-bit quants** (2-bit) can crash on nested-object tool schemas — prefer a 4-bit tag for tool calling.
