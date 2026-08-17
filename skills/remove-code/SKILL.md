---
name: remove-code
description: Remove a feature, delete dead code, drop a dependency, or simplify an abstraction. Use when the user wants to delete or clean up code.
---

# Remove Code

## Process

1. **Understand the capability to remove** (not just files): What user-facing or internal capability is being removed?

2. **Trace dependencies** before deleting anything:
   - All references to the functionality across the codebase
   - Code that ONLY exists to support this feature (can be fully deleted)
   - Code that is SHARED with other features (must be preserved)
   - Database migrations, config entries, env vars, feature flags, documentation that reference it

3. **Present the trace**: List everything to delete and everything to modify, grouped by file. Wait for user review.

4. **Execute deletion**:
   - Fully dead files: delete
   - Partially dead files: remove only dead parts
   - Update imports, exports, index files
   - Remove or update related tests

5. **Verify**:
   - Run the project's check command
   - Grep for remaining references to removed code (function names, class names, route paths, config keys) — there are always stragglers

## Rules

- Describe the CAPABILITY being removed, not files — this finds things you forgot about
- Always verify with a full check run after deletion
- Do deletion in its own PR, separate from any new feature work
- Check `.agents/common-mistakes/` for any removal-specific patterns before executing
- **Big-output discipline.** Heavy command output (project check, full `git diff`, repo-wide search, long log, large fetch) goes to `/tmp/hawk-remove-code-<step>.log`, then `rg -n '<pattern>' /tmp/hawk-remove-code-<step>.log | head -50` extracts what you need. `Read` the file only with `offset`/`limit`. See README → Big-output discipline.




## Calling models via Ollama

When a task requires calling a model via Ollama, follow these rules:

- **Thinking models emit a `thinking` block before the answer.** With too small a `num_predict` they return an **empty** `content`; with no cap they can **run away** (a 124K-token loop was observed). Always set `num_predict` explicitly in the request.
- **Always send `"num_predict"`** (e.g. 2048, or a value appropriate to the task) in the `/api/chat` `options`. This is the single most important fix — it prevents both empty responses and runaway loops.
- **Recommended options:** `temperature: 0.7`, `top_p: 0.9`, `num_batch: 512`, `repeat_penalty: 1.1`, `repeat_last_n: 64`.
- **Check the response:** if `message.content` is empty but `message.thinking` is long, the budget was too small — retry with a larger `num_predict`. If output is huge or repetitive, the cap was missing — retry with `num_predict` set.
- **Low-bit quants** (2-bit) can crash on nested-object tool schemas — prefer a 4-bit tag for tool calling.
