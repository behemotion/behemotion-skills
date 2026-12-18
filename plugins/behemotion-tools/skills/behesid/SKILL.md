---
name: behesid
description: Builds, changes, checks and simulates system dynamics models with behesid over MCP (behesid_* tools) or its CLI: orient with inspect and loops, change the model only through apply, verify with validate and run, and hand the change to a human for review. Use when working on a stock-and-flow model, running or comparing simulations, or giving a model a scenario surface.
---

# behesid

behesid is a system dynamics engine and agent toolkit. A model is a directory of YAML files
(`model.yaml`, one file per element under `sectors/<sector>/`, plus dimensions, assumptions and
references). behesid is the only writer of those files: every change goes through a changeset
that is checked before anything is written, so a broken model is never written.

## When to use

- You are asked to build, extend, correct or explain a stock-and-flow model.
- You need simulation results (a run, a time series, a comparison of parameter settings).
- You are importing a Vensim `.mdl` or XMILE model, or exporting XMILE.
- You are giving a model a scenario surface (levers, outputs, scenarios) so an application
  can let end users ask "what if", or checking a request such an application built.
- Not for statistics on raw data, and not for editing model files by hand: never write a model
  file yourself, always use `apply`, `rename` or `fix-refs`.

## Connectivity

- **MCP:** tools are named `behesid_<verb>` (`fix-refs` is `behesid_fix_refs`). Start the server
  with `behesid-mcp` (stdio, the default) or `behesid-mcp --transport http`, which listens on
  `127.0.0.1:47160` at `/mcp` and needs `Authorization: Bearer $BEHESID_MCP_TOKEN`;
  `GET /healthz` answers without a token. Through the BEHEMOTION gateway the tools keep their
  names. The server works on one model directory, set when it starts; tools take no
  `model_dir`.
- **CLI:** `behesid <verb> --json` prints exactly one JSON document. Flags are the argument
  names in [verbs.md](verbs.md) with hyphens (`max_length` is `--max-length`); a list argument repeats its flag.
- **Configuration:** defaults < `.behesid.toml` < `BEHESID_*` environment < arguments. Keys:
  `model_dir` (`model`), `store_dir` (`.behesid`), `backend` (`numpy`), `default_budget_s`
  (100), `mcp_host`, `mcp_port`. The token is read from `BEHESID_MCP_TOKEN` only.

## Workflow

1. **Orient.** `skill` (this text), `language` (equation grammar, builtins with their unit
   rules, file schemas, check rules), `inspect` (model summary; then the elements you care
   about with `depth`), `loops` (feedback structure), `trace` (what drives what), `data`
   (`action: list`: the data bindings, `data/<id>.yaml`, and what they read).
2. **Change.** Open a workspace (`workspace` with `action: open`) and pass its id as
   `workspace_id` from then on. Write a changeset, send it with `apply` and `dry_run: true`,
   read `introduced` findings and the `diff`, fix the changeset, then `apply` it for real;
   each write is one commit on the workspace's branch. Use `rename` to change an element's
   id and `fix-refs` after a merge leaves stale names. Bind a data file to an element or to a
   `DATA` read with `data` (`action: bind`) and `apply` the changeset it returns; then take a
   snapshot (`data` with `action: snapshot`) and `apply` its `pin` changeset, since runs read
   bound data only from the pinned snapshot. Put the
   `hash_after` you last saw in the changeset's `expect_hash` field, so a concurrent edit is
   a conflict instead of a lost update.
3. **Verify.** `validate` (`level: full` before handing off), `run`, then `series` for the
   lines you need, `compare` for runs side by side, and `diff` against the base. Fit
   constants to data (a stored run, a CSV file or a `calibration_target` binding) with
   `calibrate` and apply its `ops` like any changeset; find what
   matters with `sensitivity`, and which loops drive the behaviour, and when, with `dominance`.
4. **Hand off.** `review` the workspace and give the human its `review_md` path, the risk
   `tier`, the remaining findings and the `tag_command`. The human merges the branch with
   `--no-ff`, runs `validate --level full` on the result and tags it; you never tag or merge.
   Load a baseline only after `verify-baseline` says `ok`.

A changeset is a JSON (or YAML) document:

```json
{"reason": "add a cooling cup", "sources": ["ref_newton"],
 "ops": [
  {"op": "create", "element": {"id": "room", "kind": "const", "sector": "cup",
   "units": "degree", "value": "20", "references": ["ref_newton"]}},
  {"op": "update", "id": "cooling", "set": {"eqn": "(temperature - room) / cooling_time"}},
  {"op": "connect", "flow": "cooling", "from": "temperature"},
  {"op": "delete", "id": "old_rule"}
 ]}
```

Ops: `create` (one of `model`, `dimension`, `element`, `assumption`, `reference`, `lever`,
`output`, `scenario`, `narrative`, `data`), `update`
(`set` replaces whole fields, `unset` removes them; `kind` names a non-element), `delete`,
`connect`/`disconnect` (a flow's `from`/`to`; `null` is a cloud), `set-dims`, `move-sector`,
`rename`, `bind` (`data`: a binding file's content, written whole whether or not it exists),
`pin` (`snapshot`: `snapshot.yaml`'s content, written whole) and `unpin` (removes it), each
with `replaces`: the hash of the pin it replaces, or `null` when there was none (another pin there
is a conflict, exit 5: the model hash leaves the pin out, so `expect_hash` cannot guard it).
All ops apply together or not at all. Numbers keep their spelling (`0.10` stays
`0.10`).

### The scenario surface

End users never touch structure: an application lets them change **levers** and ask about
**outputs**, which you describe as model files through `apply` like any other object.

- A `lever` (`levers/<id>.yaml`) overrides a constant parameter or an aux (`target`) at the
  dims a request may address, in its `units` (they must convert to the target's), inside
  `bounds`, with the `profiles` it allows (`constant`, `step`, `window`, `ramp`) and a
  `default_profile`. Give it `label`s and `synonyms` per language: they are how a small model
  finds it. A constant a computed constant reads takes only the constant profile.
- An `output` (`outputs/<id>.yaml`) reports a stock, flow or aux (`element`) in `units` it
  converts to, with the `aggregations` a question may ask (`end_of_period`, `mean`, `min`,
  `max`, `total` for a rate, `first_below`/`first_above` with named `thresholds`) and how cells
  of dims outside `by` `combine` (`sum`, `mean`, `min`, `max`).
- A `scenario` (`scenarios/<id>.yaml`) holds lever settings (`lever`, `at`, `profile`, `from`,
  `to`, `value`) and `uncertainty` (per lever: `normal`, `lognormal`, `uniform`, `triangular`,
  `discrete`, `event` or `block_bootstrap`), on top of the scenario it `extends`. A
  `block_bootstrap` entry (`lever`, `at`, `source` a binding without dims, `block` an integer
  ≥ 1) adds a resampled residual to the lever's target: the binding's series over the model's
  periods (from the pinned snapshot, DATA020 otherwise) is the pool, and each run's path is
  blocks of `block` consecutive pool values, each block's start drawn uniformly, converted from
  the binding's units to the target's and **added** at every period after any setting (it meets
  no setting). SCEN005 an unknown binding, SCEN006 a binding with dims, SCEN008 units that do
  not convert to the target's, SCEN002 a lever with only the constant profile; SCEN007 (at
  `scenario-run`) a `block` longer than the pool. Bind the series with `use: [exogenous]`.
- A `narrative` pack (`narrative/<lang>.yaml`, `id` the language code) words an answer's facts
  in one language: `templates` per fact (`largest_increase`, `largest_decrease`,
  `first_below_scenario`, `first_below_base`, `first_above_scenario`, `first_above_base`,
  `highest_probability`, `horizon_value_scenario`, `horizon_value_base`; `none` for an answer
  without facts, `more` after the twelfth) with the placeholders `{output}`, `{at}`, `{value}`,
  `{amount}`, `{percent}`, `{units}`, `{threshold}`, `{threshold_value}` and
  `{threshold_units}` (`{{` and `}}` are braces), and the number separators `decimal` and
  `group`. behesid builds in complete `en`, `ru`, `kk` and `az` packs: a model pack overrides its
  language's key by key, and a new language falls back to English key by key and joins the
  catalogue's `languages`. NARR001 is an error: an unknown placeholder, an unbalanced brace,
  a digit in a template's own text (write numbers only through placeholders), `{percent}`
  outside `highest_probability` (it is 100 × the fact's value), a `decimal` other than `.` or
  `,`, a `group` other than none, `,`, `.`, a space, U+00A0, U+202F, U+2009 or `'`, or a
  `group` equal to `decimal`, and a number placeholder that `facts-check` would read with the
  text beside it: a `%` or a scale word (`thousand`, `млн`, `k`, ...) right after it, another
  number joined to it, or `{percent}` without its `%` — also across the end of one template
  and the start of the next. A label that is only a number (`2030`) is printed as its id.
  Put a year that `{at}` or `{value}` may print where a period
  stands — after `(`, `in`, `в`, … or before `year`, `года`, `жылы`, … — or `facts-check`
  reads it as a number. A pack is optional; review tiers its change `low` (it never changes a
  number), but adding or removing a pack for a language without a built-in one `medium` (it
  changes the languages a request may ask for).

`validate` checks them (LEVER, OUTPUT, SCEN and NARR rules). An application then asks in
steps: `scenario-schema` (pick lever and output ids), `scenario-schema` narrowed to them (fill
the request), `scenario-validate` (repair it from the hints), `scenario-run` (the answer), and
last it states the answer — the `narrative` as it is, or its own model's wording once
`facts-check` passes it against the run; when `facts-check` flags a number, it falls back to
the narrative.

## Modelling checks

Before you call a model done, work through Sterman's checks and say what you did:

- **Boundary adequacy:** are the important feedbacks inside the model, and what is exogenous?
- **Structure verification:** does each stock, flow and equation match how the system works?
  Use `loops` and `trace` to explain the structure.
- **Dimensional consistency:** `validate` must report no unit errors; never silence one by
  changing units without a reason.
- **Extreme conditions:** run with parameters at extremes (`run` with `set`) and check stocks
  stay meaningful (no negative inventories, no runaway growth that cannot happen).
- **Behaviour reproduction:** compare runs with the reference behaviour you were given, and say
  where they differ.

## Rules

- **Never fabricate data.** A parameter value comes from a cited source or is marked as an
  assumption (an `assumption` object with a `statement` and a `rationale`).
- **Cite sources.** Create `reference` objects for documents, experts and data, list them in the
  elements' `references`, and name them in the changeset's `sources`.
- **Never touch baselines.** Do not edit model files directly, do not tag or merge, and do not
  rewrite history; changes go through `apply`, `rename` and `fix-refs` only.
- Keep each changeset to one purpose, with a `reason` a reviewer understands.

## Reading the output

- Every result is a JSON object. Domain failures are data: `ok: false` with `findings` (or
  `introduced` and `existing` for writes), never an error.
- A finding has `rule_id`, `severity` (`error`, `warning`, `info`), `message`, `fix` and, when
  known, `element`, `file`, `line` and `hint`. `language` lists every rule.
- `format: concise` (the MCP default) keeps 20 findings, errors first, and 50 of any other list
  (series lines and levels of elements included), gives each cut list's full count in
  `<list>_total`, drops `doc` text and the compiled source, and cuts a diff to its first 20
  changes. Ask for `format: detailed` (the CLI default) when you need everything.
- Errors come back as a tool error (MCP) or on stderr (CLI) as
  `{"error": {"type", "title", "detail", "code", "context"}}`; `type` is `usage`, `not_found` or
  `conflict` (or `internal` for a failure behesid did not expect). `context.did_you_mean`
  suggests names when one was not found.

## Exit codes

| Code | Meaning |
|---|---|
| 0 | Done |
| 2 | Usage: a bad argument, a changeset that cannot apply (`context.op` names the op), a run (`run`, `sensitivity`, `scenario-run`, ...) that does not fit in `max_mem` (`context.needed_bytes`), `inspect` with `compiled` on a model whose bound data the store lacks (the run verbs answer that as DATA020, exit 10), or a store that cannot be written |
| 3 | Not found: the model directory, an element, a run id, a file |
| 5 | Conflict: `expect_hash` is stale, a `pin` or `unpin` op's `replaces` is not the pin there (take the snapshot again), or another writer holds the model |
| 10 | Findings: `validate`, `run`, `calibrate`, `sensitivity`, `dominance`, `loops` with `numeric` or `convert` found errors (DATA020: a run reads bound data without a usable snapshot of it), `data` could not read a binding or refused a snapshot (DATA008-017, DATA021-023), `fmt --check` found files to rewrite, a write was refused because the result had errors, `scenario-validate` or `scenario-run` gave hints, `scenario-run` found DATA020 or SCEN007, a scenario verb's model does not pass quick validation, or `facts-check` found a number the answer does not hold |
| 11 | Simulation error: the run (of `run`, at `calibrate`'s estimates, of `sensitivity`, of `dominance`, of `scenario-run` or of `loops` with `numeric`) has SIM findings (division by zero, NaN) |
| 12 | Budget exhausted: `run`, `calibrate`, `sensitivity`, `dominance`, `scenario-run` or `loops` with `numeric` outlasted `budget_s`; nothing was stored |
| 13 | Stale workspace: `review` found a newer `baseline/vN` than the workspace's base; refresh it |

Over MCP the same outcomes arrive as `ok: false` data (10–13) or tool errors (2, 3, 5).

## Caveats

- `run` over MCP has a budget of `default_budget_s` seconds (100) unless you pass `budget_s`.
  The budget covers the time loop, checked every 1000 steps, not compilation; an exhausted run
  has no `run_id`. A cached run (same model, settings and outputs) returns at once whatever the
  budget.
- Series never return in full: `run` gives summaries and `run_dir`; ask `series` for at most
  `max_points` points per line (min/max downsampled above that).
- Dimension and dimension-element renames are not supported; `rename` renames elements.
- Binding files exist: `validate` checks them (DATA001-017, DATA019, DATA024, DATA025), `data`
  lists, shows, binds and snapshots them (DATA021-023 at the snapshot). Runs read bound data (`DATA`,
  `init` and `driver` bindings) only from the snapshot `snapshot.yaml` pins, never from the
  source: DATA019 (a warning) names each binding runs read that the pin lacks or pins stale,
  and until `data --action snapshot` pins it such a run answers DATA020 (exit 10), as it does
  when the store lacks the pinned series or its copy is damaged (it hashes otherwise): take the
  snapshot again, which writes it anew. The store is one per repository — a relative
  `store_dir` is taken from the top of the main checkout, wherever behesid runs and from every
  workspace; outside git it is the working directory's. A run's id (and a scenario run's or an
  analysis') then hashes the series it reads, and its stored manifest names the `snapshot`; a
  binding runs do not read moves no id. Resampled to
  the model's periods, `DATA(b)` is per cell the value of the period holding the step's start
  (every RK4 stage of a step reads it; the first before the data, the last after it), converted
  from the binding's units where the equation needs; an `init` binding sets its stock's initial
  value (its own `init` is not evaluated; a cell without a value at the start is DATA016 at run
  time too, as when the model's start moved after the snapshot); a `driver` binding replaces
  its element's value inside each cell's data range, its equation holding elsewhere. A value
  holds over its whole period whatever its `aggregate`: a `last` value (the period's end) is
  read from the period's start. `calibrate`'s `data:<binding>` targets and a scenario's
  `block_bootstrap` pool read the pinned snapshot the same way (DATA020 when it lacks them;
  DATA019 warns of an unpinned one too). The store is not in git: a fresh clone has the pin but
  not the snapshot, so take it again there (`unchanged` says it reads the pinned data). Runs
  find each series by the hash of its normalised content, so the source's bytes may differ
  (another Parquet writer, line ends); keep a model repository's CSVs out of git's line-end
  conversion all the same, with `*.csv -text` in its `.gitattributes`. `Model-Hash` (in a
  baseline's trailers) and `review`'s head hash leave the pin out: a change of data shows in the
  diff of `snapshot.yaml`, not in them.
- `review`'s scenario pack runs at most 20 scenarios and compares at most 50 outputs, without
  uncertainty, by one grain over the default horizon, within one `default_budget_s` for the
  whole pack; the scenarios and outputs left out, and the runs the budget did not reach, are
  named in its `note`.
- Workspaces need the model directory in a git work tree; outside one, writes still happen
  and `commit.committed` is false.

## Verbs

Arguments, outputs and caveats for every verb (inspect, loops, trace, search, validate, fmt, apply, rename, fix-refs, workspace, diff, review, hook, verify-baseline, language, run, series, runs, compare, calibrate, sensitivity, dominance, convert, data, scenario-schema, scenario-validate, scenario-run, facts-check, health, skill): see [verbs.md](verbs.md).
