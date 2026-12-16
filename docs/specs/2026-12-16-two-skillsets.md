# Two skillsets: workflow/ and tools/

Status: approved 2026-12-16. Size: small change (short spec).

## Intent

beheskills holds two different kinds of skill: the **BEHEMOTION workflow for AI agents**
(spec → plan → test-first → verify → land, handoffs, deploy) and the **skills that run
BEHEMOTION tools** (behecheck, behesid, behemath). Today they sit flat at the repo top level
and are grouped only by a skill list in `scripts/plugins.json`, so a new skill can land in no
bundle (behemath did). The two sets must be separate in the source tree and ship as separate
bundles.

## Decisions (user)

- Two folders: `workflow/<skill>/` and `tools/<skill>/`.
- The tools bundle is renamed `behemotion-layers` → **`behemotion-tools`** (existing installs
  of `behemotion-layers` must reinstall).
- `scripts/install.sh` installs the tools bundle too (drops the `PER_LAYER` exclusion).
- `behemath` joins the tools bundle now.

## Design (approved)

1. `git mv` the 14 workflow skills into `workflow/`; behecheck, behesid into `tools/`; move the
   untracked `behemath/` into `tools/`. `hooks/`, `private/`, `vendor/` stay where they are.
2. `scripts/plugins.json`: each skill plugin names a folder (`"dir": "workflow"` /
   `"dir": "tools"`) instead of a skill list; `build-plugins.sh` ships every skill in that
   folder. The hooks plugin keeps `"hooks": true`.
3. `lint-skills.sh`, `install.sh`, `sync.sh`, the `skill-source-guard` hook and the
   `writing-skills` lint-path note follow the new paths.
4. Versions, patch only: `behemotion-tools` 0.1.2 (continues layers 0.1.1),
   `behemotion-workflow` 0.1.1, `behemotion-hooks` 0.1.1.
5. Docs: beheskills README / AGENTS / CONNECTIONS; umbrella CONVENTIONS §9
   (`beheskills/tools/<slug>/SKILL.md`), AGENTS, HANDOFF, README, HARNESS-PLAN
   (`beheskills/workflow/handoff/scripts/sync.sh`). Historical handoffs and archives untouched.
6. No compatibility shims at old paths.

## Non-goals

- No change to skill behaviour or content beyond path references.
- The uncommitted behecheck SKILL.md update moves with its folder unchanged.
- No commit or push here: landing goes through `land-clean` (via `omp`) as the repo requires.

## Calls left to the builder

- Exact wording of doc updates; whether lint gains a check that every skill folder sits under
  `workflow/`, `tools/`, `private/` or `vendor/` (builder's call: yes, cheap).
