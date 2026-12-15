---
name: coding-process
description: Entry point for coding tasks. Select a relevant workflow, adapt to available agent tools, and carry authorized work to completion.
---

# Coding Process

Use this workflow to orient coding work, choose useful specialist guidance, and finish the user's requested outcome.

## Process

1. **Understand the request and current state.** Identify the requested outcome, scope, acceptance conditions, and any existing changes. Before editing, inspect repository state and preserve user or teammate work. Consult applicable repository instructions, relevant standards, prior learnings, and an existing plan when those files exist and apply. Missing optional context is not a reason to stop.

2. **Choose a workflow that fits the work.** Use this table as routing guidance, not as a gate. Skill names are labels; invoke them through the current runtime's skill mechanism when available.

   | Work | Workflow | Use when |
   |------|----------|----------|
   | Focused bug or small behavior fix | `surgical-patch` | Cause and scope are clear; narrow change can fix it |
   | Bug with unclear cause or several possible layers | `fix-bug` | Diagnose before choosing a fix |
   | Small feature plan | `plan-small` | User asks for a plan or design needs review before implementation |
   | Large feature plan | `plan-large` | Multiple systems, stages, or architectural decisions |
   | Remove a feature, dead code, or dependency | `remove-code` | Capability must be removed |
   | Code or PR review | `code-audit` | Review quality, correctness, or risk |
   | Broad cleanup audit | `code-audit-hardcore` | User asks to fix related issues as part of review |
   | Large PR review | `review-large-pr` | Review scope is too large for one pass |
   | Behavior-preserving refactor | `refactor` | Improve structure without changing behavior |
   | Understand or explore a system | `learn-system` | Build a grounded model of code or architecture |
   | Review a plan | `review-plan` | Stress-test an existing plan |
   | Implement an accepted plan | `implement-plan` or `implement-plan-audited` | Work through approved increments |
   | Capture learnings after a completed cycle | `compound` | Record reusable lessons |

   If no matching skill is installed or available, continue with the same principles. A direct implementation request stays an implementation request; do not replace it with a plan unless the user asks or unresolved design risk makes that necessary.

3. **Load only useful context.** Read the selected skill and the smallest set of relevant project files. Reuse context already in the conversation. Do not bulk-read unrelated instructions or repeat an unchanged read after a tool reports a duplicate.

4. **Use tools available in this runtime.** Inspect the current tool list and choose the best available way to inspect, search, edit, execute, or delegate each step. Tool names and command examples in a skill describe capabilities; they do not require a specific API. Do not assume `Bash`, `Read`, `Write`, a fixed temporary directory, or a line-offset interface exists.

   When a call fails, keep its exact error and determine its scope. Do not retry the same unavailable call unchanged. Continue through another permitted interface only when it does not bypass a restriction on the action itself. If the runtime explicitly denies the action, or denial scope is unclear, finish independent authorized work and report the blocker. Never claim an unavailable action succeeded.

5. **Carry authorized work to completion.** Keep the user informed with concise progress. Do not hand back commands instead of doing work when an available tool can perform it. Make low-risk reversible choices from repository context and state material assumptions. Ask only when a decision belongs to the user or changes scope, risk, or outcome.

6. **Check the result against acceptance conditions.** Use checks requested by the user or required by applicable project instructions. Do not add or run tests unless the user asks. Report what changed, what you checked, what you did not check, and any real blocker.

## Rules

- Project instructions apply only within their scope. Read relevant files such as `AGENTS.md`, `CLAUDE.md`, or `.agents/` guidance when present; do not require any one layout.
- Treat `.plans/` as optional project context. Resume a relevant in-scope plan; do not let an unrelated or stale plan override the current request.
- Ask for clarification only when available context cannot resolve a material choice. For a safe, reversible detail, make a reasonable assumption and proceed.
- Delegate independent work when the runtime supports delegation and it helps. A tmux-bound `subagent` is not the only way to delegate: use the runtime's background or child-agent mechanism (for example `bg_run` with a `pi -p` child, `bg_delegate`, or `run_background`) so reviews and audits still run in a separate, independent context. Otherwise, work sequentially and complete the same outcome.
- For large outputs, prefer focused queries and bounded excerpts. Use capture, paging, or filtering available in the runtime when useful. Do not require shell redirection, a named search tool, a fixed path, or a particular file-reading API.
- Preserve real platform permissions and safety boundaries. This skill guides tool selection; it does not grant access or authorize external actions.

## Optional local model notes

Use these only when the user asks to call Ollama directly:

- Set `num_predict` for each `/api/chat` request. A low limit can leave
  the answer empty; no limit can allow runaway output.
- Use one bounded retry only when the response shows the token budget
  caused the failure. Do not repeat a failed request unchanged.
- Suggested options: `temperature: 0.7`, `top_p: 0.9`, `num_batch: 512`,
  `repeat_penalty: 1.1`, and `repeat_last_n: 64`.
- Prefer a 4-bit model tag when nested tool schemas fail on a low-bit
  model.
