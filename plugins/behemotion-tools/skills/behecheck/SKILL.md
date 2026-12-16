---
name: behecheck
description: Runs behecheck, the BEHEMOTION hybrid code-review layer (deterministic ast-grep rules plus LLM triage and semantic review), over a git range, file paths or raw code through its CLI or MCP surface, and reads the SARIF v2.1.0 findings. Use when a local hybrid code review is wanted or behecheck output needs interpreting.
---

# behecheck

behecheck is the BEHEMOTION hybrid code-review layer: deterministic static analysis
(tree-sitter + ast-grep) feeding an LLM stage, emitting **SARIF v2.1.0**. It is
runtime-portable — use whichever face your runtime exposes (CLI or MCP). The LLM is
local-first and degrades gracefully when unavailable (deterministic findings still
come back).

## When to use

- The user asks to review a diff, a commit range, specific files, or a code snippet.
- The user wants machine-readable findings (SARIF) rather than prose.
- The user wants a fully local / self-controlled review (no SaaS).

## Connectivity

**MCP surface (preferred):** the beherouter gateway (or a direct `behecheck-mcp`
server) exposes these tools, all returning SARIF-shaped JSON:

| Tool | Purpose |
|------|---------|
| `review(input, repo?)` | Run the pipeline. `input` is `{"kind": "git_range"\|"paths"\|"raw", …}`. |
| `explain(fingerprint, input, repo?)` | Re-run and return only the matching finding. |
| `rules(repo?)` | List the ast-grep rule packs. |
| `health(repo?)` | Parser + rule-engine + model readiness. |
| `search(query)` | Find the right verb. |
| `gate(tier?, only?, level?, rev_range?)` | Run the quality gates in the server's cwd (advisory). Off unless the server has `BEHECHECK_MCP_GATE=1`. |
| `gates(tier?)` | The resolved gate table (mandatory and development). |

`input` shapes:
- `{"kind": "git_range", "repo_path": ".", "rev_range": "HEAD~1..HEAD"}` (empty
  `rev_range` = working tree vs HEAD)
- `{"kind": "paths", "repo_path": ".", "paths": ["a.py"], "rev_range": null}`
- `{"kind": "raw", "files": [{"path": "a.py", "text": "…"}]}`

Behind the beherouter gateway (or on any host other than the repo's) `{"kind": "raw"}` is
the only workable input: `git_range` and `paths` read the server's filesystem, which does
not hold the caller's checkout. Send the file text yourself.

**CLI (verb-core):**

```bash
behecheck review --range HEAD~1..HEAD      # SARIF to stdout
behecheck review --paths src/a.py,src/b.py
behecheck review --raw-file file.py
cat file.py | behecheck review --stdin
behecheck health
behecheck explain <fingerprint> --raw-file file.py
behecheck                                  # no-arg: live readiness
```

## Reading the output

SARIF lives at `runs[0].results[]`. Each result has `ruleId`, `level`
(`error`/`warning`/`note`), `locations[0].physicalLocation` (`artifactLocation.uri`
+ `region.startLine`), a stable `fingerprints["behecheck/v1"]` (use it with
`explain`), and `properties.source` (`deterministic`|`llm`) + `properties.inDiff`.
`runs[0].invocation.executionSuccessful=false` + the `toolExecutionNotifications`
notes mean the run **degraded** (e.g. model offline) — deterministic findings are
still valid.

## Exit codes (CLI)

`0` clean · `10` findings present, or (`gate`) a blocking gate failed · `1` internal
error · `2` usage/precondition · `3` not found · `6` unavailable (`health --strict`).
Errors go to stderr as the beheaxi envelope `{"error": {type, title, detail?, code}}`;
stdout carries only results. Over MCP, errors are `ToolError`s with `{code, message,
hint}` text.

## Quality gates

Before reporting work done, run the gates and read the result:

```bash
behecheck gate --tier done --json     # exit 10 = a blocking gate failed; fix, re-run
behecheck gates --tier done           # what would run, per gate, with provenance
```

`--json` prints SARIF (one `run` per gate, `tool.driver.name` = `behecheck/<gate>`); without
it you get compact markdown feedback with `file:line`, rule, message and the command that
reproduces each failing gate. Use `--only lint,tests` for a quick pass.

`behecheck attach --agent claude` (Claude Code hooks) and `--agent git` (pre-commit /
pre-push) wire **mandatory** runs: hooks call `behecheck hook <agent>-<event>`, which
ignores `BEHECHECK_*` env and CLI args and reads only the preset + `.behecheck.toml`. A
`gate` run you start yourself (CLI or MCP) is **advisory**: it accepts overrides and never
satisfies a mandatory run. Do not edit `.behecheck.toml` to weaken a gate: the `integrity`
gate blocks that in an agent session. `--allow-config-change` is for humans on the CLI
and is not exposed over MCP. The MCP `gate` tool needs `BEHECHECK_MCP_GATE=1` on the
server.

## Caveats

- The `ast-grep` binary is required for deterministic rules; if missing, only the
  LLM stage runs and a note is emitted. Check `health` first.
- The LLM stage needs a reachable local model; otherwise it is skipped (degraded).
