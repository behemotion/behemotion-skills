---
name: deploy
description: Ships the current repo by executing its root DEPLOY.md runbook (BEHEMOTION CONVENTIONS §11) with pre-flight checks, verification and a report, and stops when the repo has no DEPLOY.md. Use when a release is ready to go to its live host or artifact registry, or the user asks to deploy.
---

# /deploy

Ship one release of **the current repo** by following its own runbook, `DEPLOY.md` at the repo
root. This skill is the checklist around that runbook; it carries no repo-specific steps. A repo
whose deployment needs more than its runbook can say replaces this skill with its own
`.claude/skills/deploy/SKILL.md` containing the line `<!-- beheskills: local -->`, and
`sync.sh` then leaves it alone.

## Step 0 — Preconditions

Stop at the first one that fails.

- **A runbook exists.** No `DEPLOY.md` at the repo root → stop and tell the user the
  repo is not deployable (its `AGENTS.md` "Repo docs" table says why). Do not improvise a deploy
  from `README.md`, compose files or memory.
- **The tree is clean and pushed.** `git status --short --branch` must be clean, on
  the branch the runbook names (default `main`), and level with its remote. Unlanded work → run
  `/land-clean` first.
- **Secrets stay where `DEPLOY.md` § Configuration & secrets says they live** — never in echoed
  commands, tracked files or the report.
- **Version bumps are patch only** unless the user explicitly approves minor or major.
- **Verify is part of the deploy** (Step 4): without it the deploy is not done.

## Step 1 — Read

1. Read `DEPLOY.md` fully. Then read `CONNECTIONS.md` § Runs on (host, runtime, SSH access) and
   `AGENTS.md` § Build / test.
2. If `DEPLOY.md` disagrees with `CONNECTIONS.md`, the code (ports, image names, manifests) or
   the umbrella's `docs/CONVENTIONS.md` §7 — stop and show the user the contradiction before
   touching anything.

## Step 2 — Pre-flight

1. Run the suite exactly as `AGENTS.md` § Build / test lists it (it mirrors CI). Red → stop.
2. If the repo ships a beheaxi CLI: `uv run beheaxi conformance "<slug>" --json` exits 0 (needs `uv`
   and beheaxi in the dev dependencies; if missing, note it in the report and continue).
3. Version consistency: every place the runbook names (pyproject, chart, CHANGELOG heading, tag)
   carries the same new version.

## Step 3 — Deploy

Execute `DEPLOY.md` § Deploy step by step, in order. Show each command before running it when it
mutates a remote host, registry or cluster. Pause and ask on anything the runbook marks as
destructive (migrations, data moves, credential rotation).

## Step 4 — Verify

Execute `DEPLOY.md` § Verify. At minimum: the health check the runbook names passes (`/healthz` answering
`{"status": "ok"}` for HTTP services) and the
release's headline change works once through the live surface. Failure → `DEPLOY.md` § Rollback,
then report.

## Step 5 — Report

Version shipped, commands run (no secret values), verification output, anything skipped and why,
and the rollback path. If the runbook was wrong or incomplete, say exactly where and propose the
`DEPLOY.md` edit — the runbook is fixed in the repo, not worked around.
