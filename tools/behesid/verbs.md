# behesid verbs

Per-verb reference for the behesid CLI and MCP tools. Read the section for the verb in use.

## Contents

- inspect
- loops
- trace
- search
- validate
- fmt
- apply
- rename
- fix-refs
- workspace
- diff
- review
- hook
- verify-baseline
- language
- run
- series
- runs
- compare
- calibrate
- sensitivity
- dominance
- convert
- data
- scenario-schema
- scenario-validate
- scenario-run
- facts-check
- health
- skill


## inspect

The model summary (id, time, counts, sectors, dimensions, `model_hash`), or with `elements` each
element's equation, units, doc, provenance, upstream to `depth` levels and `used_by`.
`compiled: true` adds the generated code and parameter layout. CLI: `--element` repeats. `workspace_id` works in that workspace instead (see `workspace`).

## loops

Feedback loops, each with its elements, link polarities and loop polarity (`positive`,
`negative`, `unknown`). `containing` keeps loops through one element; `max_length` and `limit`
bound the search; `truncated_by` says why it stopped early. A link is `?` when its sign cannot
be proved from the equations (an `IF` on the source, `SIN`, `MOD`, ...); with `numeric: true`
one run at the model's values gives each `?` link the sign its effect showed (`+` or `-` when it
never changed sign; otherwise it stays `?`), `numeric` marks those links, and `findings` holds
the run's SIM findings (`ok: false`, exit 11). `budget_s` bounds that run (over it the signs stay
`?`, `budget_exhausted`, exit 12). A numeric sign is what the run did, not a proof: check it at
other values. `workspace_id` works in that workspace instead (see `workspace`).

## trace

Causal paths from `element` to `to` (shortest first); without `to`, every element it reaches by
distance; with `upstream: true`, what it depends on, plus the assumptions, references and data
bindings behind it. `max_length` and `limit` bound the paths. `workspace_id` works in that workspace instead (see `workspace`).

## search

Elements matching `text` (in ids, labels, units, docs, equations and values; each match names
its `fields`), `kind`, `sector`, `tag` or `dimension`, at most `limit`, with `total` and
`truncated`. `workspace_id` works in that workspace instead (see `workspace`).

## validate

The check catalogue at `level: quick` (schema, references, units, dimensions, graph) or `full`
(the documentation checks too). `ok` is false when there is an error; `counts` tallies by
severity. `workspace_id` works in that workspace instead (see `workspace`).

## fmt

Rewrites model files in canonical form under the model lock. `check: true` only reports the
files that would change (`ok: false` when any would). Files that do not parse are listed in
`unparseable`, left alone, and make `ok` false. A rewrite is committed as `apply`'s writes are
(`agent`, `session`, `llm_model`; reason "canonical form"). `workspace_id` works in that workspace instead (see `workspace`).

## apply

Applies a changeset — `text` (the document itself; over MCP always this) or `file` (a path the
server reads). The ops apply in memory; `validate --level quick` runs on the result; the files
are written only when it reports no error. `dry_run: true` does everything but the write.
Output: `ok`, `written`, `hash_before`/`hash_after`, `writes`, `deletes`, `introduced` and
`existing` findings, `rewrites` and the semantic `diff`. CLI: without `--file` it reads stdin.
In a git work tree the written paths, and only those, are committed at once: the subject is the
`reason`, the trailers `Changeset-Id`, `Reason`, `Agent`, `Behesid-Validation`, one `Source` per
entry of the changeset's `sources`, and `Agent-Session`/`LLM-Model` when known. `agent`,
`session` and `llm_model` set those (else `BEHESID_AGENT`, `BEHESID_AGENT_SESSION`,
`BEHESID_LLM_MODEL`; `agent` then defaults to your MCP client's name, on the CLI to
`human:<git user.name>`). `commit` reports it: `committed`, `sha`, `changeset_id`, `message`,
and a `note` saying why nothing was committed (no git work tree, git missing, git refused). `workspace_id` works in that workspace instead (see `workspace`).

## rename

Renames `element` to `to`: every reference the parser finds, flow ends, the file name, and
`renamed_from`. Labels, docs and longer names are untouched. `dry_run: true` writes nothing.
Same output and commit as `apply` (`agent`, `session`, `llm_model`). `workspace_id` works in that workspace instead (see `workspace`).

## fix-refs

Respells references to names that are no longer elements through the element whose
`renamed_from` lists them. A name listed by more than one element is refused with the
candidates. `dry_run: true` writes nothing. Same output and commit as `apply` (`agent`,
`session`, `llm_model`). `workspace_id` works in that workspace instead (see `workspace`).

## workspace

Per-task git worktrees (the model directory must be in a git work tree). `action: open` makes
branch `ws/<id>` and the worktree `<store_dir>/wt/<id>` from the newest `baseline/vN` tag (from
`HEAD`, with a note, before the first baseline); `name` is the id (a lowercase slug, at most 40
characters; default `ws-` and 12 hex digits). When the model directory is already in a linked
worktree, that worktree is the workspace. `action: list` shows every workspace with its `head`,
`base`, `stale`, uncommitted `changed` paths and lease. `action: close` with `workspace_id`
removes a worktree behesid made, refusing while it has uncommitted changes; the branch stays
unless `delete_branch: true`. `action: refresh` rebases the workspace onto the newest baseline,
or aborts on a conflict and reports the paths (a conflict error; nothing changes). The store
keeps itself out of git (it writes its own `.gitignore`); a worktree whose directory was
deleted is no workspace (`git worktree prune`).

Pass the id as `workspace_id` to every model verb to work there. The first write takes the
workspace's lease for your `session` (else your `agent`; over MCP your session is the MCP
session) for 30 minutes from your last write; a write from another session meanwhile is a
conflict naming the holder. Inside a workspace's worktree every write is that workspace's,
named or not. A write to a stale workspace (a newer baseline exists) succeeds with a warning.

## diff

The semantic diff between `base` (a branch, tag or commit) and `head` (another ref; by default
the working tree of the model directory, or of the workspace `workspace_id` names): objects
added, removed, changed field by field and renamed, with equation references and a text diff,
and `loops`: the feedback loops `added`, `removed` and `repolarised` (each side searched with
`loops`' default bounds; `truncated` when a search stopped at them). A loop through a renamed
element reads as one removed and one added. Nothing is checked out.

## review

The pre-merge report of the workspace `workspace_id`, for a human: its last commit against its
base (the newest `baseline/vN`, or before the first baseline the commit it shares with the main
worktree). It holds the semantic diff, the loop changes, provenance coverage (the share of
added, changed and renamed elements with both `provenance` and `references`), the risk `tier`
(`low`: only docs, labels, tags and citations; `medium`: constant values, lookup points or an
element's units too; `high`: anything else — the model's time or units, any loop change —
included), the head's full validation, and a before/after default run
(no overrides, the model's method, `default_budget_s`) with its divergences ranked as `compare`
ranks them. Commits whose `Agent` is yours (`agent`; `session` matches `Agent-Session`) are
marked self-authored. It writes `review.md` and `review.html` to `<store_dir>/reviews/<id>/`
and returns their paths, `review_hash` and each workspace's `tag_command`: the exact
`git tag -s baseline/vN` a human runs on the merge commit after merging the branch with
`--no-ff` (none while the head has validation errors: that baseline would not verify). You
never run it. A stale workspace is not reviewed: `ok: false`, `stale: true`
(exit 13); refresh it first. A workspace not reviewed yet is refused (a conflict) while
`max_open_reviews` (5) open workspaces have reviews. `all_low: true` reviews every open
workspace whose changes are all low-tier and whose head validates into one report, without
runs and without tag commands (each merge changes the next one's hashes; tag each from its
own review); workspaces it cannot review are named in `notes`.

When either side's model has a scenario and an output (and validates), a **scenario pack**
is added beside the default run (`runs` as without it, `pack` holds the pack): every scenario
of either side (sorted, the first 20) runs through `scenario-run` on each side that has it —
the scenario as `base`, `uncertainty: none`, `language: en`, the outputs both sides have (id
order, at most 50) each with the head's first aggregation, `by` the finest grain both sides
accept, `threshold` (when an output's aggregation is `first_below` or `first_above`) the first
threshold every such output names on both sides — an output that would leave none is compared
by its next aggregation, or not at all (named in `note`), and the pack's `threshold` says which — no comparison to the base, the default horizon — stored like any `scn_` run. An output
whose aggregation the other side does not offer, or whose units differ, is not compared (named
in `note`). The whole pack shares one `default_budget_s`: each run gets what remains, and the
runs it does not reach are `not_run`. Per scenario and side it reports `ok`, `run_id`,
`budget_exhausted`, `not_run`, `hints` and `errors` (a side is null when it lacks the
scenario); where both sides answered `ok`, each output's `scenario` value per period is
compared (`compared`, and `diverged` beyond 1e-6), and `divergences` ranks the 20 largest of
the pack (`rel` null when infinite: a crossing that moved, a period only one side has).

## hook

`action: install` writes two git hooks (into the directory git uses; `core.hooksPath`
honoured): `commit-msg` refuses a commit that touches a model file without the trailers
`Changeset-Id`, `Reason`, `Agent` and `Behesid-Validation`, and `pre-commit` refuses staged
model files that are not in canonical form, as the index holds them. A commit that touches no
model file passes untouched; behesid's own commits pass; `--amend` keeps HEAD's model files,
so it needs the trailers too (only `git commit --no-verify` skips the hooks, and `review`
then shows the commit without an `Agent`). A `git merge` commit passes `commit-msg`: its
merged commits carry the trailers (a `--squash` commit does not). A hook that is not behesid's
is never replaced (a conflict) unless `force: true`; `action: uninstall` removes behesid's hooks
only.
`action: check-msg` (with `file`, the message file) and `action: check-staged` are what the
hooks run; they are hook-internal, and you do not call them.

## verify-baseline

Checks the `baseline/vN` tag `tag` and reports each check: `name` (the tag object carries this
name, so an old signed tag copied to a newer name fails), `signature` (git's `verify-tag`, GPG
or SSH as git is configured; a lightweight tag has none), `trailers` (the message carries `Model-Hash`, `Validation-Hash`,
`Review-Hash` and `Rationale`), `model-hash` and `validation-hash` (recomputed from the model
at the tagged commit, the validation at `level: full`) and `valid` (that validation finds no
error). `ok` is false when any check fails (exit 10). Load a model only from a tag this
verifies. Read-only; it never checks anything out.

## language

The equation grammar and operator precedence, every builtin with its signature, unit rules,
example and doc, the file schema ids, and the check rules with their severity and fix. Read it
before writing equations.

## run

Simulates the model: `set` overrides constants (`"name=value"`, `"name[e1,e2]=value"`),
`method` is `euler` or `rk4`, `outputs` picks elements (default: stocks, flows and auxes),
`budget_s` bounds the time loop. Returns `run_id`, per-output summaries (start, end, min, max, mean),
findings and `run_dir`; over MCP the run's files also come as resource links. A repeated request
is `cached`. `workspace_id` works in that workspace instead (see `workspace`). An element that
an output file names with `thresholds` adds `crossings` to its summary: per such output,
output cell (`at`, one element per output dim; null for an output without dims) and threshold,
its `value` in the output's units and the first saved time the output's line — the element's
cells combined by the output's `combine` over the dims it lacks, as `scenario-run` reads it —
is strictly below (`first_below`) and above (`first_above`) it, a calendar label or the time
number, null when never. A line that starts beyond a threshold is first beyond it at the
first saved time. An ensemble crosses on its mean line. A summary lists at most 20
crossings (output, then cell, then threshold); `crossings_total` counts them when there are
more. Labels name saved time points, so a
crossing at the last point is labelled at `stop`, a period after the last one a scenario
request may name.

`runs` above 1, or any `sample`, runs an ensemble: `sample` draws constants per run
(`"name=normal(mean, sd)"`, `lognormal(mean, sd)`, `uniform(min, max)`,
`triangular(min, mode, max)`; a constant with dims and no subscript draws each element),
`sampling` is `lhs` (Latin hypercube, the default) or `random`, and `seed` (default 0) fixes the
draws, including those of random builtins (NORMAL, UNIFORM, ... in equations), so the same request
gives the same numbers. An ensemble stores the mean, sd, min, max and p10/p50/p90 of each output
over the runs at every saved time; its summaries add the end value's `end_p10`, `end_p50`,
`end_p90`, and `ensemble` reports the runs, seed and samples. Its outputs must fit in `max_mem`
(`BEHESID_MAX_MEM`, default 2GiB), or the request is refused with the bytes it needs.

## series

One element's lines from a stored run: `run_id`, `element`, an optional window `from_time` and
`to_time` (a time value, or a calendar date when the model has one), at most `max_points`
points per line (default 120; above that min/max downsampled, `downsampled: true`).
For an ensemble run `stat` picks the statistic over its runs (`mean`, `sd`, `min`, `max`, `p10`,
`p50` — the default — or `p90`); a single run takes none. CLI: `--from-time`, `--to-time`.

## runs

The stored runs, newest first, at most `limit` (default 20): `run_id`, when it was stored, its
size, `ok`, the model id and hash, method, backend, behesid version, timings and
`ensemble_runs` (an ensemble's number of runs; null for a single run). Calibrations and
sensitivity analyses are not runs: they are kept apart, under their own ids.

## compare

Compares stored runs with the first of `runs` (2 to 20 run ids, sharing a time grid). For each
output both saved, each line's relative difference `|b - a| / max(|a|, |b|)` is taken at every
saved time; a line that differs reports its values and `delta` at the `start`, the `end` and the
time of its `largest` difference, that largest difference `rel` (`null` when infinite: one side
not finite), and `first_divergence`, the first time `rel` exceeds `rtol` (default 1e-6). Lines
are ranked by `rel`; `identical` counts the lines that never differ, `diverged` those past `rtol`.
Outputs saved with other dimensions are listed in `reshaped`, not compared. An ensemble run is
compared through its median (`p50`) over its runs.

## calibrate

Fits constants to data and proposes them; it never changes the model. `params` names what to
fit: `"name"` within the constant's `range`, or `"name=[low, high]"` (a constant with dims fits
each element; `"name[e1,e2]=[low, high]"` one). `prior` adds `"name=normal(mean, sd)"`.
`targets` gives the data: `"output=run:<run_id>"` (a stored run's values; an ensemble's p50;
every cell of an array output unless one is named), `"output=<file.csv>"` (columns `time` and
`value`, in any order, each time once; a time is a number or, with a calendar, a date; one
cell: `"output[e1,e2]=..."`) or `"data:<binding>"` (a binding with use `calibration_target`:
its `binds` element is the output, every cell of it with a value one target `output[e1,e2]`,
a point per model period, resampled and converted to the output's units and compared where
its `aggregate` puts it: `first` with the output at the period's start, `last` at its end,
`sum` and `mean` with the output's mean over the period's saved times (its value at the
period's middle when none is saved inside it); read from the pinned snapshot, so DATA020 when
`snapshot.yaml` lacks it, as for runs).
Points outside the model's time or the `from_time`/`to_time` window, and empty values, are
left out. Residuals are divided by the data's sd, so targets in other units add up; `weights`
(`"target=2"`) multiplies one. `loss` is `wsse` (default) or `huber` (robust to outliers).
`optimizer` `auto` takes `lbfgsb` (gradient search from the current values) on the jax backend,
with exact gradients, and `de` (differential evolution, then `lbfgsb`) on numpy; `max_iter`
bounds each, `seed` fixes both and random builtins. Returns `estimates` (value, start, bounds,
`se` and a 95 % interval — null when the data cannot pin an entry down —, `at_bound`), per
target `points`, `mse`, `mape`, `r2`, the Theil shares `theil_um` (bias), `theil_us` (spread)
and `theil_uc` (unsystematic) and the residuals' lag-1 `autocorr`, `converged` and
`gradient` (`exact` or `differences`). `ops` (also
`ops_file`) is a changeset setting the fitted values, guarded by `expect_hash`: review it, add
`sources`, and pass it to `apply`. `set`, `method` and `budget_s` are as in `run`; over budget,
`best` holds the best values so far and nothing is stored. Stored as `calibration_id`
(`cal_...`) with `fit.csv` (data against model at each point); a repeated request is `cached`.
`workspace_id` calibrates that workspace's model.

## sensitivity

Ranks constants by their influence on outputs. `vary` takes `"name=dist(a, b)"` as `run`'s
`sample` does (`uniform(min, max)` for a plain range); without it every constant with a `range`
varies over it, except those `set` holds. `design` is `oat` (each constant alone from its low to its high: the ends of a
uniform or triangular, the 5th and 95th percentiles of a normal or lognormal; 2k + 1 runs),
`morris` (the default: elementary effects over `samples` trajectories, default 10; k + 1 runs
each) or `sobol` (first and total order indices; `samples` a power of two from 16, default
256; `samples` (k + 2) runs). Each cell of each of `outputs` (default: every stock) is a metric: its
`end` value (the default) or its `mean`, `min` or `max` over the saved times (`metric`). Per
metric, `influences` ranks the varied entries by `score` — oat `|y_high - y_low|`, morris
`mu_star`, sobol `total` — with each design's detail; a score is null when a run was not finite.
Every run draws the same random-builtin numbers (from `seed`), so noise does not pass for
influence. `set` fixes other constants, `method` and `budget_s` are as in `run`. The analysis is
stored as `analysis_id` (`sens_...`) with `table.csv`, every ranking as a table; a repeated
request is `cached`. A design needing more than 100,000 runs, or memory beyond `max_mem`, is
refused. `workspace_id` analyses that workspace's model.

## dominance

Which feedback loops drive each stock, and when (Loops That Matter). One run at the model's
values (`set`, `method`, `seed` and `budget_s` as in `run`) is re-evaluated at every step: a
link's score is the share of the change in its target's equation that the source alone caused,
signed by the link's direction of effect; a loop's score is the product of its link scores,
per element of every dim its elements have (`level`): a loop through a `SUM` is one loop per
summed element, the sum's score shared out by each element's change. An outflow a
non-negative stock caps is scored by its equation, before the cap; the cap is not scored. `loops`
lists every loop found, as `elements` and as the `nodes` scored (a delay or smooth through its
hidden stocks `__<element>__d<k>`; a loop of one hidden stock is the call's own draining loop),
with `polarity` (`positive`, `negative` or `mixed` over the run) and `peak`; a loop through a
`DELAY_FIXED` is `unscored`. For each stock cell of `stocks` (default: every stock), `periods`
give the dominant loop over time — the one with the largest share of the stock's loop scores
— with its mean `share`, and `loops` ranks the loops through it by mean share; `shifts` lists
each change of dominant loop. `max_length` (nodes, hidden stocks included) and `limit` bound
the loop search as in `loops` (`truncated_by`). Stored as `analysis_id` (`dom_...`) with
`loops.csv` (every loop's scores) and `relative.csv` (every stock cell's shares); a repeated
request is `cached`. A run whose steps do not fit in `max_mem` is refused. `workspace_id`
analyses that workspace's model.

## convert

Writes files, so it counts as mutating. Imports XMILE (`.xmile`, `.stmx`, `.itmx`, `.xml`) or Vensim `.mdl` from `input` as a changeset — in the
output, written to `out`, or built straight into the new or empty directory `to_dir` — with
import findings and the source-name-to-id map `names`. Exports the model with `to: xmile` and
`out`. Neither `out` nor `to_dir` may lie inside the model directory (`to_dir` may be a new
or empty model directory itself). `workspace_id` works in that workspace instead (see `workspace`).

## data

The model's data bindings (`data/<id>.yaml`); it writes no model file. `action: list` gives
each binding (`file`, `source`, `available` — the source is installed —, `use`, `binds`,
`units`, `frequency`, `aggregate`, `dims`), the `sources` a binding may name (`files` built in,
others from installed packages; `notes` says which were left out) and the DATA findings of
quick validation. `action: show` with `binding` fetches its series through its source and
reads it: `rows`, `used`, `missing`, `periods` (first, last, count), and per cell (`at`, its
dimension elements) `first`, `last`, `count`, `min`, `max`, `mean` and the `periods` and
`values`, min/max downsampled above `max_points` (default 120); `cells_total` counts the cells
(concise shows 10, detailed 200). `from_period` and `to_period` keep the periods between two
labels of the binding's frequency (`2025-03`, `2025-Q1`, `2025`, `2025-03-01`, or a number for
`time`); either may be left open. A source that is not installed, cannot be opened or read,
or fails, is DATA008; DATA009-017 say what in the rows does not fit (`ok: false`, exit 10). `action: bind`
builds a binding with id `binding` from `source` (default `files`; an unknown one is a usage
error), `key` (`"name=value"`, repeatable; for `files` `path` relative to the model
directory, a `.csv` or `.parquet` file — the suffix is the format — in no hidden directory,
even through a symlink (one inside the model directory is the binding's, not a model file),
and the `time` and `value` columns, default `time` and `value`), `binds` (an element), `use`
(repeatable; default `calibration_target` with `binds`, else `exogenous`), `units` (default
the element's), `frequency` (default the model's clock), `aggregate` (default `sum` for a flow,
`first` for a stock, else `mean`), `dim` (`"dim=column[:via]"`, repeatable, `via` `id` or
`codes.<name>`; default the element's dims, each read by id from a column named as the
dimension), `label` (English) and `doc`; it checks the model with it (the binding's findings
and those it causes), reads its series as `show` does unless `no_fetch`, and without an error
returns `changeset`: one `bind` op, guarded by `expect_hash`. It writes no file: pass the
changeset to `apply` (CLI: `behesid data --action bind … --json | jq .changeset | behesid apply`,
or `> bind.json` through `jq .changeset` and `apply --file`). On a binding that
exists, a bind starts from it: each flag given replaces its field (`key` one name each, `dim`
and `use` the whole field, `label` the English label) and every other field, `references`
too, is kept; the defaults above are for a new binding. A binding read from the snapshot (`init`, `driver`,
one an equation reads with `DATA`, a `calibration_target`, a scenario's `block_bootstrap` pool)
binds with DATA019 until a snapshot pins it. Resampled
to the model's periods, each period gets one value: `sum` adds up the source's periods in it
(or shares a coarser one out evenly), `mean` averages them, `first`/`last` take the earliest or
latest. So a `sum` binding from other periods than the model's has `units` per model period —
the units of a period's total, `item/month` for daily item counts on a monthly model, never
the rows' `item/day` or a bare `item` (DATA025, an error: read as a rate per day the totals
would be off by the periods' ratio); `show` gives the source's own values, with a note saying
so. The aggregate also says when a value holds: `first` at the period's start, `last` at its
end, `sum` and `mean` over the whole period (see `calibrate`). A binding file may also hold `checks`, what a
snapshot accepts of it: `max_shrink` (a fraction in `[0, 1)`, default `"0"`) and `spot` (a list
of `{period, at: {dim: element}, value, tolerance}`, one element of each of its dims; DATA024
when one does not fit). `snapshot.yaml`, at the model directory's top, pins the snapshot runs
read (its `hash` and per binding `spec`, `normalised`, `rows`, `cells`, `first`, `last`); it is
not in the model hash, and changes only through the `pin` and `unpin` ops. `action: snapshot`
fetches every binding through its source and reads it, checks it against the pinned snapshot
and the binding's `checks` — DATA021 (error) the rows that made a value fell by more than
`max_shrink` of the pinned `rows`, the period range shrank, or a cell of the pinned series has
no value now (each named; the pinned count stands in when the store lacks that series); DATA022
(error) a spot check has no value or misses by more than its tolerance; DATA023 a cell of the
binding's dims with no value at all (an error for a binding runs read — `DATA`, `init`,
`driver` — else a warning), and for a binding runs read also a cell with values but none
once resampled to the model's periods (a `sum` whose periods are all partial); DATA016 an
`init` binding whose start period is a gap once resampled to the model's periods —, then
writes the snapshot to the store
(`<store_dir>/snapshots/<hex>/`: `raw/`, `normalised/`, `manifest.json`) and each normalised
series by its own hash (`<store_dir>/series/<hex>.json`, what runs read) — a sound copy there is
kept, a damaged one moved aside (`.<hex>.damaged.<n>`) and written again; a store it cannot
write is a usage error (exit 2) — and
answers `snapshot` (`hash`, `location`, and per binding its pin entry, `source`, `used`,
`missing`), `unchanged` (the pin already pins this data: every binding's `spec` and
`normalised` hash, whatever the raw bytes) and otherwise `changeset`: one `pin` op for
`apply`, naming the pin it `replaces`. `accept_shrink` (a binding id, repeatable) lets that binding's DATA021
through as a warning, for a change you expect. Any error (a binding finding, a source failing
— DATA008 —, a row finding, an acceptance error) answers `ok: false` (exit 10) and writes
nothing. A model binding no data answers `ok: true` with a note and no snapshot. `data` has
no budget: `show`, `bind` and `snapshot` wait for each source, so a third-party source must
time out on its own (the built-in `files` source reads local files). Runs read the
snapshot the pin names, never the source (see Caveats): after the source changes, take a new
snapshot and `apply` its pin, or the runs keep the pinned data. `workspace_id` works
in that workspace instead
(see `workspace`); a workspace reads the files committed on its branch, so commit a new data
file and refresh the workspace before binding it there.

## scenario-schema

The model's scenario surface, for an application that lets a small model ask "what if": the
`catalogue` (levers with their units, `bounds`, `dims` and profiles; outputs with their
aggregations and thresholds; scenarios; the model's time `form`, `first`, `last` and `grains`;
the narrative `languages`), labels and synonyms in `language`; `selection`, the JSON Schema of
step one (choose lever and output ids); and `request_schema`, the JSON Schema of a request —
every id and dimension element an enum, bounds as minimum and maximum, one variant per lever
and profile with exactly the fields it needs — narrowed to `levers` and `outputs` when given
(step two; an empty `levers`, over MCP, offers no lever — on the CLI `--levers` names at least
one). Unnarrowed, a question may use only the dims every output has. The schema accepts
nothing the model cannot answer, and is stricter where that helps a small model (every lever
setting names its profile; values are numbers in the lever's units); `scenario-validate`
checks the rest (overlaps, a window's order, two grains, a threshold every user names). A model that does
not pass quick validation answers with its `findings` (exit 10). Concise drops doc text. `workspace_id`
reads that workspace's model.

## scenario-validate

Checks a scenario request (spec §10.3) — the question an end user's application asks: an
optional `base` scenario, a `horizon`, lever settings (`id`, `at`, `profile` `constant`, `step`,
`window` or `ramp`, `from`, `to`, `value`, optionally in other `units`), `uncertainty`
(`none`, or `scenario` with `runs` and `seed`), `language` and the `question` (`outputs`,
`filter`, `by` a time grain and dims, `aggregate`, `threshold`, `compare_to_base`). Over MCP
give it as `request` (an object) or as JSON `text` (or a `file` the server reads); on the CLI
with `--file PATH` or on stdin. `at` and `filter` name an
element, a subrange, a list of them, or `"*"` for every element. A valid request comes back
normalised:
every default filled in, elements listed in declaration order with subranges expanded (a
dimension whose every element is named is left out, which means the same), values in the
lever's units. Otherwise `ok` is false and `hints` say what to change, each with `path`,
`code`, `message` and, when known, `allowed` and `did_you_mean`. Two settings of one target
(one lever's, or two levers' on it) may set a cell only at different times (`overlap`). What a
run could not answer is a hint here too: a grain with a period of the horizon shorter than the
model's saved spacing (`grain_not_available` at `question.by`, `allowed` the grains that fit)
and a table over 10,000 rows (`too_large`), so a request this accepts is one `scenario-run`
runs. A model that does not pass quick validation answers with its `findings` instead. Exit 10 when not ok (hints or findings). `workspace_id`
checks against that workspace's model.

## scenario-run

Answers a scenario request, given as for `scenario-validate` (MCP: `request` or `text`, or a
`file` the server reads; CLI: `--file PATH` or stdin), which checks it first — hints or a model failing quick validation come
back as there (`ok: false`, exit 10) and nothing runs. The **base** is the request's `base`
scenario (absent: the model as written); the **scenario** is the base with the request's lever
settings, a request's setting of a lever replacing the base's. A setting acts on the share of
each time step it covers (a 3-day window on a one-week step acts on 3/7 of it; exact under
`euler`, near at a setting's edges under `rk4`): a `window` over its periods, a `step` from
`from` on, a `ramp` blending into its value from `from` to the end of `to`. It wins over any
lever's uncertainty on its target while it is active. With `uncertainty: scenario` each side
runs `runs` times with draws from the base's uncertainty (`seed`; run r's draws do not depend
on `runs`); base run r and scenario run r use the same draws, so a delta is the levers'
effect, not noise. A `block_bootstrap` path is added after every setting (each step reads
only the periods it covers, so its cost per step does not grow with the horizon); its pool is
read from the pinned snapshot, and the `run_id` then hashes the pool's series (`uncertainty:
none` drops it and reads nothing). `table` has one row per period of `by`'s grain that meets the horizon
(`period`, `partial` when the period reaches outside it — for grain `time`, when a point's
interval to the next saved point does) and per element of the `by` dims, cells of other dims
combined by each output's `combine`; `columns` give each output's `aggregate`, `units` (its
values'), `delta_units` (its delta's) and `threshold` (`id`, `value`, `units`), and its
`fields`: `scenario`; with `compare_to_base` also `base`, `delta` (scenario − base) and
`delta_pct`; with uncertainty `scenario` and `base` are means over the runs (a crossing's are
medians), plus `p10`, `p50`, `p90` and, for `first_below`/`first_above`, `probability` (the
share of runs crossing in the period) and `base_probability`. Aggregations: `end_of_period` is
a stock's value at the period's end and a flow's or aux's last saved value in the period;
`total` integrates the saved values over the period; `mean`, `min`, `max` read its saved
points. A crossing is the period label of the first saved time strictly past the threshold
(`units` null), its delta in model time units (`delta_units`). `facts` are statements a
narrative may make, each checkable against the table (`metric` — `largest_increase`,
`largest_decrease`, `first_below`, `first_above`, `highest_probability`, `horizon_value` — with
`output`, `series`, `at` the row, `value`, `units` as the column gives them). `narrative` is
those facts as template text in the request's `language` (the model's `narrative/<lang>.yaml`
pack over the built-in `en`, `ru`, `kk` or `az` one; at most 12 sentences), every number in it a
fact's value rounded to what it shows, so `facts-check` passes it; it is null when the answer
is not `ok`. Show it, or your own wording checked with `facts-check`. `request` echoes
the normalised request, exactly what ran; `model_hash` is the model's; `backend` the backend
that computed the table (the backend is not in the id, so a `cached` answer names the one that
computed it when it was stored, which may not be yours). Stored as `run_id`
(`scn_...`, a hash of the model, the workspace's base version, the request — its `language`
too — the integration method and the behesid version, and the series of bound data it reads)
with `table.csv`; a repeated request is `cached`. A model reading bound data, or a
`block_bootstrap` pool, without a usable pinned snapshot is DATA020, and a `block` longer than
its pool SCEN007 (`ok: false`, exit 10; nothing runs). Runs with SIM findings still answer
(exit 11); `budget_s` bounds planning, compiling and the runs (over it
nothing is stored, `budget_exhausted`, exit 12; MCP gives `default_budget_s` when absent). Runs
and rows beyond `max_mem` are refused with the bytes they need (exit 2). Concise keeps 50 rows and 50 facts (`rows_total`, `facts_total`); facts are found
over every row, so a concise fact may point at a row past the 50 kept — ask `detailed`, or a
narrower question, to see it. `workspace_id` runs that workspace's model.

## facts-check

Checks every number and period a text states against a stored scenario answer: `run_id` (a
`scn_...` id from `scenario-run`; another kind of id is a usage error, exit 2, an unknown one
not found, exit 3) and the text as `text` or a `file` (CLI: `--text`, `--file PATH` or stdin;
at most 1 MiB). Use it before you show an end user your own wording of an answer. Numbers are
read in the separators of the answer's language (`1,080.5` in `en`, `1 080,5` in `ru`, `kk` and `az`;
`language` names a built-in language to read them in instead), with signs, `%` and scale words
(`k`, `million`, `млн`, `мың`, ...); a number touching a letter (`P10`, `Q1`) is not one, nor
are the labels, element ids and units the answer's narrative prints; `1.08e3` is one number. A
scale word that starts the table's units written whole (`28.41 thousand/month` in units
`thousand/month`) is units, not a scale.
A number matches a value of the table or the facts within the rounding it shows (`709.2` is
709.15 to 709.25; `3,600` is 3,550 to 3,650, and trailing zeros never count for more than
two significant digits: `1,000` is 950 to 1,050), and `0` only a value that is 0; a percent
matches a `delta_pct` or a probability, and a period (`2026-03`, `2026-Q1`,
`2026-01..2026-12`, `2026-11-01`) one of the run's period labels. A bare year (`2026`) is a period only where
a period stands — after `(`, `in`, `since`, `в`, `до`, … or before `year`, `г.`, `года`,
`жылы` — and a number anywhere else (`falls by 2026 items`). A date as `DD.MM.YYYY` (two-digit
day and month, as `ru`, `kk` and `az` write it; also a range's side) is read as the day it names
(`01.11.2026` matches the label `2026-11-01`, so only a run labelled by days holds it); `MM.YYYY`
is a number: write a month as the run labels it (`2026-11`). `ok` is
true when every one matched (a text without numbers is `ok`); `numbers` lists each in text
order with `text`, `kind` (`number`, `percent`, `period`), `value`, `matched` and `source`
(the fact, table cell or period it matched; null when unmatched), with the counts `checked`
and `unmatched`. Exit 10 when not ok: change or drop each unmatched number, never the table, or state the
answer's `narrative` instead.
Concise keeps every unmatched number and the first matched ones up to 50 (`numbers_total`).

## health

Whether behesid can serve: `status` (`ok` or `degraded`), version, the model directory and
whether it exists, whether runs can be stored, the backend, and the `problems` behind a
degraded status.

## skill

This text: the workflow, the rules and one section per verb.
