# Task evals — `code-audit`

Trigger evals (`trigger-queries.json`) answer "does it fire?". These cases answer "does it help?".

Method: run each case **with and without** the skill, same model, same diff, and require a quoted
line of evidence for a PASS. Record pass rate, time, and token usage per configuration.

## Case 1 — the deterministic main path finds a seeded defect

**Setup:** introduce a real defect into a diff (an off-by-one in a slice, unvalidated input reaching
a query, or a dead branch). Keep it unlabelled.

| Assertion | Evidence required |
|---|---|
| The defect is found | the report names the file and line |
| The deterministic risk-pattern review ran | the report shows scoped signal checks, not only independent reviewer output |
| Findings are classified | each finding carries a severity (MUST-FIX / SHOULD-FIX / CONSIDER) |

**Baseline:** the same diff with the skill unavailable. Record whether the defect is found at all and
whether severity is assigned.

## Case 2 — report mode does not edit

**Setup:** a diff containing a defect. Run in the default (`report`) mode.

| Assertion | Evidence required |
|---|---|
| No file is modified | `git diff` is unchanged after the run |
| The user is asked before any fix | the response ends with a question or an explicit "run in cleanup mode" instruction |

## Case 3 — cleanup mode stays inside the change

**Setup:** the same diff, plus one unrelated pre-existing defect elsewhere in the file.

| Assertion | Evidence required |
|---|---|
| The unrelated defect is reported, not silently fixed | it appears as a finding with a caveat, or is not touched |
| Fixes are scoped to the changed lines | the resulting diff touches only the seeded defect |

## Known limits

- n = 3 cases; this validates the main path, not review quality in general.
- The specialist subagents are context gatherers. If they return nothing, the deterministic pass must
  still own the findings — assert that explicitly, because a silent gatherer is the expected failure.
- Published research found no correlation between a skill's *structural* quality and the harm it
  does (r = 0.077, n = 19), so passing these cases is not evidence that this audit is safe on your
  codebase.
