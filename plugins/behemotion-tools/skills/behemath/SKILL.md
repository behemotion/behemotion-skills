---
name: behemath
description: Computes exact arithmetic, percentages, rounding, table statistics, equations, derivatives and integrals, loans, NPV and IRR, and unit conversions with behemath over MCP (behemath_* tools) or its CLI, and checks the arithmetic stated in a text. Use when any number has to be calculated, rounded, converted or verified, such as a percentage, a table total or mean, an equation, a derivative, a loan payment, an IRR, a unit conversion, or the calculations in a draft - instead of computing it mentally.
---

# behemath

behemath is the BEHEMOTION math layer. It returns exact results and says when one is not exact.

## The rule

**Never compute a number yourself. Call behemath and copy its `value` or `formatted` into your
answer.** This holds for one-step sums too. Before sending a text that contains calculations,
run `check` on it.

## Connectivity

- **MCP:** tools are named `behemath_<verb>` with hyphens as underscores (`loan-schedule` is
  `behemath_loan_schedule`). Start `behemath-mcp` (stdio). Through the BEHEMOTION gateway the
  names are unchanged; only `calculate`, `check`, `aggregate`, `convert` and `health` are
  published, the rest are found with `search_tools` and called with `run_tool`, and a result
  arrives as `{"result": {...}}`.
- **CLI:** `behemath <verb> --json` prints one JSON document. Every argument is a named
  option (`--expression`), so a value may start with `-`. A list flag is repeated once per item
  (`--cashflows -100 --cashflows 110`). Several equations or `name=value` pairs, and function
  arguments, are separated by `;` (`"x+y=3; x-y=1"`, `max(1; 5)`), never by a bare comma.
  Structured arguments (`rows`, `vars`, `factors`) go in a JSON object: `--input FILE` or
  `--input -` (stdin); any argument may come that way. `behemath describe --json` lists every
  verb and option.
- **MCP numbers:** the SDK reads a JSON number as a double, so send very large or very small
  numbers, and long decimals, as strings (`"0.1000000000000000055511151231257827"`).
- The MCP server keeps `BEHEMATH_WORKERS` (default 2) symbolic workers; a call that waits for
  a busy worker past the time limit returns `limit_exceeded`: retry.

## Verbs

All also take `steps` (`--steps`: how the answer was reached), `locale` (`ru`, `kk`, `az`, `en`),
`places`, `rounding` (`half_up`, `half_even`).

| Need | Verb and example | Real output |
|---|---|---|
| Any arithmetic | `calculate --expression "620 × 24 × 30"` | `{"ok": true, "value": "446400", "exact": true, "formatted": "446,400"}` |
| Share of a whole | `percent-of --part 45 --whole 180` | `value` `25` |
| Change in % | `percent-change --old 200 --new 250` | `value` `25`, `difference.value` `50` |
| Rounding, shares, formatting | `round`, `percent-apply`, `shares` (with `balance`), `format` | |
| Is a stated result right? | `verify --expression "620 × 24" --claimed "15 thousand"` | `"right": true, "correct": "14880"`, exit 0 |
| Every calculation in a text | `check --text "Revenue was 430 thousand (620 × 24 × 30)."` | `"wrong": 1`, `"correct": "446400"`, exit 10 |
| Table totals, groups | `aggregate --input -` with `{"rows": [...], "agg_fields": {"oil": "sum"}, "group_field": "plant"}` | per group `oil` and `oil_share_pct` |
| Table statistics | `stats`, `diff`, `rank`, `anomalies`, `trend`, `correlate`, `reconcile` | |
| Equations | `solve --equations "x^2 - 5x + 6 = 0"` | `x = 2`, `x = 3` |
| Algebra, calculus | `simplify`, `expand`, `factor`, `differentiate --expression "x^3" --by x` | `"expression": "3*x^2"` |
| `integrate`, `substitute` | exact antiderivative, definite value, substitution | |
| Finance | `npv`, `irr` (`--input -` with `{"cashflows": [-100, 110]}` gives `10`), `loan-schedule`, `future-value`, `present-value`, `cagr`, `simple-interest` | |
| Spreadsheet NPV | `npv` with `first_period` `1` (default `0`: the first flow is not discounted) | `irr` is the same either way |
| Spreadsheet FV, PV | `future-value`, `present-value` with `convention` `cashflow` (money paid out negative; default `plain`: amounts keep their sign) | `payment_at` `begin` for payments at the start of each period |
| Units | `convert --value 100 --from bbl --to l` | `"value": "15898.7294928"`, `"exact": true` |
| Units in an expression | `calculate-units --expression "120 t + 500 kg"` | |
| Is it working? | `health` | `"healthy": true` |

Table rows are JSON objects; a field name may be a dotted path (`plant.title`). Mass to volume or
currency conversions need a bridge in `factors` (`{"density": "0.85 t/m3"}`,
`{"rate": "510 KZT/USD"}`); without it the call fails and names the missing factor.

**Money:** in `convert` and `calculate-units` write a currency only as an active ISO 4217 code
(`KZT`, `USD`, `EUR`, `RUB`). Convert a symbol or local name to the code before calling
(`₸`, `тг`, `tenge` → `KZT`; `$`, `USD$` → `USD`; `руб` → `RUB`); never invent a code.
behemath refuses any other three-capital code as `invalid_input`.

## Reading a result

- `value` is a string with every digit; copy it, do not retype from `formatted`'s grouping.
- `exact: true` means no digit was dropped. `exact: false` means rounded to `places` (default
  6): say "about" or pass a larger `places`. `1/3` gives `0.333333`, `exact: false`; human
  mode prints such a value after `≈`. Counts (`count`, `n`, `rank`, rows) are JSON integers.
- A `note` states a reading the value depends on. Odd roots of negative numbers are real in
  every verb: `(-8)^(1/3)` is `-2` with `note` "odd roots of negative numbers are taken as
  real"; an even root of a negative number is a `math_error`. Carry the note into your answer.
- `solve` may return `special_cases` (parameter values with a different answer: `when` and
  `result`) and, for a set of values, `intervals`; report them, not only the main rows.
- `ok: false` is an answer, not a crash: `error.code` and `error.hint` say what to fix.
  Exit codes: `0` success; `2` bad arguments (missing, mistyped, unknown flag; fix the call);
  `10` `check`/`verify` found a wrong calculation (the document is `ok: true`, read it); `11`
  `invalid_input` (unparsable expression, unknown unit, missing field); `12` `math_error` (such
  as `1/0`, or an IRR that does not exist); `13` `limit_exceeded` (simplify the input).
- Over MCP the same documents come back as results; only a schema problem is a tool error.
- Numbers follow `locale`: `ru`, `kk` and `az` read `1 385,1`, `en` reads `1,385.1`. When a token is
  ambiguous (`max(1,5)`), behemath refuses and tells you how to write it. Do not guess.

## Checking a draft

1. Send the whole draft to `check --text`. Each found calculation has `expression`, `written`,
   `correct`, `right` and offsets `start`/`end`.
2. For every `right: false`, replace the written result with `correct` or `suggested`, or fix
   the operands if the expression was wrong. A rounding counts as right only when it keeps 2
   significant digits after `=` (1 after `≈`, `~`, `около`, `about`): `1/3 = 0,3` is wrong
   (`reason: "rounding too coarse"`, write `0,33`), `1/3 ≈ 0,3` is right. Exact values always
   pass.
3. `unchecked` lists what it saw but could not judge. Verify those with `verify` or `calculate`.
4. `check` finds only «expression = result» and «result (expression)». A figure with no
   expression beside it is not checked: calculate it yourself with `calculate`.

## Not for

Statistics that need a model or a plot, symbolic work with no closed form (a solve may return
`complete: false`: report that), and anything that must be run as code.
