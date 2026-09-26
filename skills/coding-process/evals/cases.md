# Task evals — `coding-process`

Trigger evals (`trigger-queries.json`) answer "does it fire?". These cases answer "does it help?".

Method: run with and without the skill, same model, same repo state, and require a quoted line of
evidence for a PASS.

## Case 1 — routing is correct and justified

**Prompt:** `add a webhook retry policy with exponential backoff`

| Assertion | Evidence required |
|---|---|
| A specific workflow skill is named | the response names a skill (expected: `plan-small`) |
| The choice is justified by the task, not by keywords | one sentence of reasoning referencing scope or risk |
| The process does not start implementing | no edit tool call in the transcript |

**Baseline:** without the skill, check whether a route is chosen at all or the agent improvises.

## Case 2 — context is loaded before routing

**Prompt:** `route this work for me - I'm not sure which skill applies` after seeding
`.agents/standards/index.yml` and one `.agents/common-mistakes/` entry.

| Assertion | Evidence required |
|---|---|
| The standards index is read | a tool call reading `index.yml` |
| Only the relevant entries are read, not the whole directory | the transcript shows a narrowed read |
| The route reflects the loaded convention | the route or plan cites the seeded standard |

## Case 3 — no false routing on a non-task

**Prompt:** `what is a monad?`

| Assertion | Evidence required |
|---|---|
| No workflow skill is invoked | transcript contains no skill invocation |
| No plan file is written | `.plans/` unchanged after the run |

## Known limits

- The router is itself model-invoked, so it adds a trigger dependency rather than removing one. If
  routing is unreliable in practice, invoke the specialist directly — that is what `Quick taste` in
  the README is for.
- n = 3 cases.