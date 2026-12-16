# Two skillsets (workflow/ + tools/) Implementation Plan

> **For agentic workers:** use skill `executing-plans` (subagent mode recommended, or inline mode) to implement this plan task by task — or, when continuing in a fresh session, first use `handoff` with target `self` to write a resume document, then resume with `act` on it. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Split beheskills' flat skill folders into `workflow/` and `tools/`, each shipped as its own Claude Code plugin (`behemotion-workflow`, `behemotion-tools`).

**Architecture:** A skill's folder decides its bundle: `scripts/plugins.json` gives each skill plugin a `dir`, and `build-plugins.sh` ships every `<dir>/*/SKILL.md`. Lint, install, sync and the source-guard hook follow the new paths. No shims at old paths.

**Tech Stack:** bash, jq, rsync, git.

**Spec:** `docs/specs/2026-12-16-two-skillsets.md`

## Global Constraints

- Folders: `workflow/<skill>/` and `tools/<skill>/`; `hooks/`, `private/`, `vendor/` unchanged.
- Bundles: `behemotion-workflow` 0.1.1, `behemotion-tools` 0.1.2 (replaces `behemotion-layers`), `behemotion-hooks` 0.1.1. Patch bumps only.
- `install.sh` installs workflow, tools and hooks plugins.
- No commits here; landing goes through `land-clean` via `omp`.
- `bash scripts/lint-skills.sh` must print `clean`.

## Review Focus

- A `SKILL.md` left at the repo top level (outside the four roots) → lint error, never silently unshipped.
- Two skills with the same name in different roots → build and install fail loudly.
- Old `~/.claude/skills` / `~/.agents/skills` links pointing at removed top-level folders → install.sh removes them as stale (existing stale-link loop).
- `sync.sh` run from the umbrella with the new path finds `handoff`, `land-clean`, `deploy` (its `../..` resolves to `workflow/`).

---

### Task 1: Move the folders

- [ ] `mkdir workflow tools`; `git mv` act handoff land-clean deploy workprep designing-features writing-plans executing-plans developing-test-first debugging-systematically verifying-before-completion reviewing-code working-in-worktrees writing-skills → `workflow/`; `git mv behecheck behesid tools/`; `mv behemath tools/`.
- [ ] Check: `ls */SKILL.md` prints nothing.

### Task 2: plugins.json + build-plugins.sh

- [ ] `plugins.json`: replace the workflow `skills` list with `"dir": "workflow"`, version `0.1.1`; layers entry → name `behemotion-tools`, `"dir": "tools"`, version `0.1.2`, description/intro/keywords mention behemath; hooks version `0.1.1`; marketplace description says "workflow skills, tool skills and guardrail hooks".
- [ ] `build-plugins.sh`: skills come from `$root/<dir>/*/SKILL.md` (sorted); `fail` on a duplicate skill name across plugins; README rows unchanged in form; README source line says "edit `<dir>/<skill>/` there".
- [ ] Run `bash scripts/build-plugins.sh` → `built: behemotion-workflow 0.1.1 (14 skills), behemotion-tools 0.1.2 (3 skills), behemotion-hooks 0.1.1 (0 skills)`; `plugins/behemotion-layers/` gone.

### Task 3: lint-skills.sh

- [ ] Discovery: `find workflow tools private vendor -mindepth 2 -maxdepth 2 -name SKILL.md`.
- [ ] New error: any `./*/SKILL.md` at depth 2 outside `plugins/`, `.claude/`, `.opencode/`, `docs/` → "skill outside workflow/, tools/, private/, vendor/".
- [ ] `skill_exists`: check `workflow/`, `tools/`, `private/`, `vendor/`.
- [ ] `vendor` detection unchanged.
- [ ] Verify the new error: `mkdir stray && printf -- '---\nname: stray\ndescription: x. Use when y.\n---\n' > stray/SKILL.md && bash scripts/lint-skills.sh` → reports stray; then `rm -r stray`.

### Task 4: install.sh, sync.sh, hook

- [ ] install.sh: `PLUGINS=(behemotion-workflow behemotion-tools behemotion-hooks)`; drop `PER_LAYER` and its skip; `shipped` = skill folders under each installed plugin's `dir`; source discovery = `find workflow tools private vendor -mindepth 2 -maxdepth 2 -name SKILL.md`; header comment updated; uninstall `behemotion-layers@behemotion-skills` when present.
- [ ] sync.sh: comments/usage → `<beheskills>/workflow/handoff/scripts/sync.sh`; variable `beheskills` renamed `skills_dir` (it is `workflow/`). Logic unchanged.
- [ ] `workflow/handoff/HANDOFF.template.md`: "canonical template in `beheskills/workflow/handoff/`".
- [ ] `hooks/skill-source-guard.sh`: deny messages name the canonical folder by probing `$skills/{workflow,tools,private,vendor}/$name`; sync path updated. `hooks/README.md` unchanged in substance.
- [ ] `workflow/writing-skills/SKILL.md:78`: lint path is `../../scripts/lint-skills.sh` from any skill folder.
- [ ] Run `bash hooks/tests/run.sh`, `bash -n` on all scripts, `bash scripts/install.sh --dry-run`, and from the umbrella `bash beheskills/workflow/handoff/scripts/sync.sh --dry-run`.

### Task 5: Docs

- [ ] beheskills README (skills table split into Workflow / Tools sections with new paths, install commands, migration note for `behemotion-layers`), AGENTS.md (status, layout, invariants), CONNECTIONS.md (paths).
- [ ] Umbrella: CONVENTIONS §9 (`beheskills/tools/<slug>/SKILL.md`, `beheskills/workflow/...`), AGENTS.md, HANDOFF.md, README.md, HARNESS-PLAN.md live path references. History untouched.
- [ ] Rebuild plugins, `bash scripts/lint-skills.sh` → `clean`.
