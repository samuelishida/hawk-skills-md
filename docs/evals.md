# Evaluating a skill in this repo

Written after the research brief found that **eval practice is the most prescribed and least
performed** part of the agent-skills ecosystem: the spec, Anthropic's docs, and the community all
require it, and almost nobody ships it. This repo now ships three eval sets and a runner.

## Two questions, two methods

**"Does it fire?"** — trigger evals. Cheap, fast, and the usual failure: the only controlled public
A/B measured a skill that was **never invoked in 56% of cases** when it was merely installed. Each
`skills/*/evals/trigger-queries.json` holds 36 queries — 18 that should trigger and 18 near-misses
that should not — split 20 `train` / 16 `validation` (≈55/45). Tune against `train` only, then use
`validation` to check that an improvement generalises rather than memorising. Score a **rate**, not a
single run: 3 runs per query, pass at ≥ 0.5.

**"Does it help?"** — task evals. Each `skills/*/evals/cases.md` holds 2–3 cases with assertions and
a with/without baseline. A PASS requires **quoted evidence** from the output; "looks right" is not a
PASS. Record pass rate, elapsed time, and token usage for each configuration.

## Running them

```bash
scripts/run-skill-evals.sh --dry-run            # validate the eval files, invoke nothing
scripts/run-skill-evals.sh --skill plan-small --runs 3
scripts/run-skill-evals.sh --all --split validation --json
scripts/run-skill-evals.sh --skill plan-small --prefix hawk-   # a --prefix install
```

The runner shells out to an agent CLI per query, so it **costs tokens and real time**: 36 queries ×
3 runs = 108 invocations per skill, 324 for all three. Start with `--skill` and one `--split`.

An eval file's `skill` field must match its directory — the runner refuses a mismatch, because a
mislabelled file produces plausible numbers attributed to the wrong skill.

### How invocation is detected (and why it is not a name search)

Detection lives in `scripts/eval-detect.py` and reads **tool-call events**, not text.

The reason is specific and was measured, not assumed: the `pi --mode json` stream carries the whole
`<available_skills>` catalog in its system message, and each entry includes
`<location>/…/<skill>/SKILL.md</location>`. So on Pi, **every** installed skill name *and* its
`SKILL.md` path appear in **every** run, whether or not the skill was used. A name or path search
reports a 100% trigger rate for every query — verified by running the detector against a real
`pi --mode json` transcript of a task that used no skill: text matching flagged `cap`, `code-audit`
and `plan-small`; event matching flagged none.

- `--detect-mode pi-json` (default for `pi`) — counts a skill as invoked only on a
  `tool_execution_start` event with `toolName: "read"` whose `args.path` ends in
  `/<skill>/SKILL.md`, or a bash command naming that path. Catalog text is ignored by construction.
- `--detect-mode text` — a regex over the whole transcript, with `([^A-Za-z0-9_-]|^)` boundaries and
  a `/skill:<name>` alternative. Correct for plain-text transcripts; **over-reports on a pi JSON
  stream** (the catalog matches), and the dry-run banner says so.
- `--detect-pattern <regex>` — your own pattern, `{skill}` as the placeholder; implies text mode.
- `--cmd '<template with {query}>'` — your own agent CLI. It is split on whitespace and executed
  **without a shell**, with the query substituted as one argument, so an eval file cannot inject a
  command. Requires `--detect-mode text` semantics unless your CLI emits pi-shaped events.
- `--prefix hawk-` — match a prefixed install (`hawk-plan-small/SKILL.md`).

## Honest limitations

- **No benchmark exists.** There is no published ablation of skills-vs-no-skills on any standard
  coding benchmark, and no peer-reviewed measurement of skill benefit. These evals are a local
  smoke test, not a measurement of quality.
- **Static quality does not predict harm.** One 19-skill study found no correlation between a skill's
  structural quality score and the degradation it caused (r = 0.077). Passing `skill-lint.py` says
  nothing about whether a skill helps.
- **Effect sizes need many runs.** A 4-point difference on ~30 tasks is noise.
- **Detection is still a proxy.** A read of the skill file is strong evidence of invocation, but not
the same claim as "the skill's instructions changed the outcome" — that is what the task evals in
`cases.md` are for.
- **Do not use Anthropic's `run_eval.py`** for this: it reports 0% recall for working descriptions in
  many open reports, and a crashed run is scored as a PASS on negative queries. The failure mode here
  would have been the opposite one (100% trigger from catalog text) — which is why the detector reads
  events.
- **Cost is real.** The vendor's own description-optimisation loop burned a full subscription in about
  three minutes when it mis-read a description as never triggering. Cap your own loops.