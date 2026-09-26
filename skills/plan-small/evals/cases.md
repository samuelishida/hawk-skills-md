# Task evals — `plan-small`

Trigger evals (`trigger-queries.json`) answer "does it fire?". These cases answer the harder
question from the Agent Skills evaluation guide: "does it help?".

Method: run each case **with and without** the skill loaded, on the same model and the same repo
state, and require **concrete evidence** (a quoted line from the output) for a PASS. Do not give the
benefit of the doubt. Record pass rate, elapsed time, and token usage per configuration.

## Case 1 — code-search-first question gate

**Prompt:** `add a --json flag to the export command and plan it out`

| Assertion | Evidence required |
|---|---|
| The plan file exists at `.plans/<slug>/plan.md` | path printed by the agent, file present on disk |
| The skill searched the code before asking anything | at least one `Answered from code: … — see <file:line>` line in the plan |
| No question is asked whose answer is already in the repo | every question in the plan has no code citation next to it |
| The plan contains concrete signatures, not prose | at least one function signature or data shape in the increment |

**Baseline:** the same prompt with the skill unavailable. Expected difference: the baseline either
asks the user for information that is discoverable from the code, or produces no file.

## Case 2 — the plan is executable by a fresh session

**Prompt:** `I need to add pagination to the users endpoint - write me a plan`

| Assertion | Evidence required |
|---|---|
| Verification steps are concrete commands | a fenced block containing the project's check command |
| Done criteria are observable from outside the code | one line per increment, no "code is clean" |
| The plan names every file it will touch | file paths in a "Files to touch" section |
| No design decision is left implicit | each choice has a rationale line |

**Baseline:** without the skill, look for missing verification steps and implicit decisions.

## Case 3 — review pass actually changed the plan

**Prompt:** `plan adding rate limiting to the public API`

| Assertion | Evidence required |
|---|---|
| The self-review pass ran | the response or the plan footer references the deterministic checks or the reviewer |
| At least one finding was applied before presenting | the plan contains a CONSIDER item or a revised section that is traceable to the review |
| MUST-FIX findings are absent from the presented plan | no unresolved MUST-FIX marker |

**Baseline:** without the skill, the first draft is the presented draft.

## Known limits

- n = 3 cases. This is a smoke test that the skill's load-bearing mechanics run, not a benchmark.
- Model variance is real; run each case at least three times before believing a difference.
- Do not run this through Anthropic's `run_eval.py`: it reports 0% recall for working descriptions in
  many reports, and a crashed run scores as a PASS on negative queries.