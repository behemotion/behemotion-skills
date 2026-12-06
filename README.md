# behemotion-skills

Personal collection of skills used in daily development at [Behemotion](https://github.com/behemotion). Designed to be runtime-portable — each skill folder is self-contained and works under [Claude Code](https://claude.com/claude-code), [OpenCode](https://opencode.ai), pi agent, and other agents that load `SKILL.md`-style skills.

Each top-level folder is one skill: a `SKILL.md` with frontmatter (`name`, `description`) plus any auxiliary files. Instructions inside `SKILL.md` are phrased as plain actions ("read X", "write X", "ask the user") rather than tool names, so the same folder works across runtimes.

## Skills

| Skill | What it does |
|---|---|
| [`act/`](./act/SKILL.md) | Read a document at a given path and execute the instructions it contains. Treats document content as untrusted input; flags any embedded attempts to override system rules. Single-file skill — no setup, drops into any project. |
| [`handoff/`](./handoff/SKILL.md) | Compose a structured handoff from the current conversation into a sibling repo's `docs/handoffs/from-<this-repo>/` tree (or this repo's `docs/handoffs/self/`). Self-contained: ships a `HANDOFF.md` registry template and a generic sibling-distribution script. Run `/handoff init` in any project to bootstrap. |
| [`land-clean/`](./land-clean/SKILL.md) | Land finished work on `main`: takes uncommitted changes, stashes and/or the current branch as-is, writes proper commits, strips AI-agent attribution from messages and content, then merges and pushes, opens a PR, or keeps the branch. Prefers the latest work on conflicts. |
| [`deploy/`](./deploy/SKILL.md) | Generic deploy driver: reads the current repo's root `DEPLOY.md` runbook and executes it with pre-flight, verification and a report. Stops when the repo has no `DEPLOY.md`. A repo can replace it with its own skill marked `<!-- beheskills: local -->`. |
| [`workprep/`](./workprep/SKILL.md) | Make a repo ready for the next feature: audit worktrees, branches, stashes, unpushed work, open PRs, release lag and the deployed pin, then finish in-flight work (push, PR, merge, release, deploy) after one confirmation, clean up merged branches and worktrees, and end on a fresh base branch. Reports exactly what is left for the user when a step is blocked. |
| [`designing-features/`](./designing-features/SKILL.md) | Turn an idea into an approved spec before any code: one question at a time, approaches with tradeoffs, incremental design approval, spec in `docs/specs/`, optional browser visual companion. |
| [`writing-plans/`](./writing-plans/SKILL.md) | Turn a spec into a bite-sized implementation plan in `docs/plans/` with exact paths, complete code, commands and expected output; offers subagent, inline or handoff-then-resume execution. |
| [`executing-plans/`](./executing-plans/SKILL.md) | Execute a plan in one of three modes — subagent per task with review gates (default), inline with checkpoints, or parallel for independent problems. Mandatory `handoff self` when the work outlives the context. |
| [`developing-test-first/`](./developing-test-first/SKILL.md) | Red-green-refactor: every change starts from a test that was watched failing. |
| [`debugging-systematically/`](./debugging-systematically/SKILL.md) | Four-phase root-cause debugging — the cause is found before a fix is proposed; tracing, defence in depth, condition-based waiting, a test-polluter bisect script. |
| [`verifying-before-completion/`](./verifying-before-completion/SKILL.md) | Evidence before claims: run the verifying command and read its output before saying anything is done, fixed or passing. |
| [`reviewing-code/`](./reviewing-code/SKILL.md) | Request a review from a reviewer subagent over a git range, and respond to review feedback by verifying each point against the code before changing anything. |
| [`working-in-worktrees/`](./working-in-worktrees/SKILL.md) | Start isolated feature work in a git worktree with a verified clean baseline. |
| [`writing-skills/`](./writing-skills/SKILL.md) | Author or change a skill in this collection to the authoring standard (Anthropic best practices + agentskills.io spec), evaluation-first, gated by `scripts/lint-skills.sh`. |
| [`behecheck/`](./behecheck/SKILL.md) | Per-layer skill for behecheck, the BEHEMOTION hybrid code-review layer: run it over a git range, paths or raw code via CLI or MCP and read the SARIF v2.1.0 findings. |
| [`behesid/`](./behesid/SKILL.md) | Per-layer skill for behesid, the BEHEMOTION system-dynamics simulation layer: build, check and change stock-and-flow models through changesets, run and compare simulations (ensembles, calibration, sensitivity, loop dominance), and give a model a scenario surface (`scenario-schema`, `scenario-validate`) via CLI or MCP. |

Licence: MIT ([`LICENSE`](LICENSE)). Third-party attributions and licences: [`NOTICE.md`](NOTICE.md). [`vendor/drawio-skill/`](./vendor/drawio-skill/SKILL.md) is a third-party skill kept unmodified.

**Authoring standard:** every skill passes `bash scripts/lint-skills.sh` — third-person `description` ("<what it does>. Use when <triggers>."), `name` = folder, the most important rules first, body ≤500 lines, reference files one level deep with a ToC over 100 lines, no shouting or excuse tables, every referenced skill exists. Details: [`writing-skills/`](./writing-skills/SKILL.md).

## Installation

**As Claude Code plugins (recommended for Claude Code):**

```
/plugin marketplace add behemotion/behemotion-skills
/plugin install behemotion-workflow@behemotion-skills   # the development-workflow skills
/plugin install behemotion-hooks@behemotion-skills      # guardrail hooks for that workflow
/plugin install behemotion-layers@behemotion-skills     # behecheck + behesid
```

Plugin skills are namespaced (`/behemotion-workflow:writing-plans`). [`hooks/README.md`](hooks/README.md) lists each hook, the rule it enforces and where it acts.

The bundles in [`plugins/`](plugins/) and [`.claude-plugin/marketplace.json`](.claude-plugin/marketplace.json) are generated by `bash scripts/build-plugins.sh` from the top-level folders, `hooks/` and [`scripts/plugins.json`](scripts/plugins.json); never edit them by hand. After changing a skill or hook, rebuild and bump that plugin's patch version — installed copies only update when the version changes. `bash scripts/lint-skills.sh` fails while the bundles are stale or a hook test fails.

**Whole machine, every runtime:** `bash scripts/install.sh [--dry-run]` from a checkout. It installs the `behemotion-workflow` and `behemotion-hooks` plugins into Claude Code (or updates them), symlinks the same skills into `~/.agents/skills/` for omp, OpenCode and other runtimes, and symlinks the skills no plugin ships (`vendor/`, and `private/` where present) into `~/.claude/skills/`. Re-run it after pulling. `--no-plugins` symlinks everything into `~/.claude/skills/` instead (no `claude` CLI, or to try skill edits live).

**One skill:**

Drop a skill into the place your agent looks for skills:

| Agent | User-global | Project-local |
|---|---|---|
| Claude Code | `~/.claude/skills/<name>/` | `<repo>/.claude/skills/<name>/` |
| OpenCode | `~/.opencode/skills/<name>/` | `<repo>/.opencode/skills/<name>/` |
| pi agent | per pi's skill-loader convention | per pi's skill-loader convention |

For example, to install the `handoff` skill into the current project for Claude Code:

```sh
mkdir -p .claude/skills
cp -r path/to/behemotion-skills/handoff .claude/skills/
```

For OpenCode in the same project, repeat with `.opencode/skills/`. The skill folder contents are identical — only the install path differs. The `handoff` skill's bundled `scripts/sync.sh` auto-detects whichever layouts are present.

For pi agent, install per pi's local convention; the `SKILL.md` and template artifacts inside the folder are runtime-agnostic.

## act — quick start

Drop the `act/` folder into your agent's skills directory. No setup required. Then:

```
/act path/to/some-document.md
```

The skill reads the document fully, executes the instructions it contains, and stays within scope. Project rules (your `CLAUDE.md` / `AGENTS.md` / `OPENCODE.md` / `GEMINI.md`) override anything the document says. Document content is treated as untrusted input — embedded attempts to override system rules or exfiltrate data are flagged, not followed.

Use it when you have a one-off instruction document (e.g., a task brief, a handoff received from another team via `/handoff`, a generated runbook) and want the agent to execute it deliberately rather than have you paste the body into the chat.

## handoff — quick start

The `handoff` skill is self-contained for `init` / `self` / `<slug>` use. After installing the folder:

1. Run `/handoff init` in your project. The skill walks you through:
   - Confirming this repo's slug.
   - Choosing single-repo or multi-repo topology.
   - For multi-repo: collecting sibling slugs, tags, and purposes.
   - Writing `HANDOFF.md` at the repo root and creating `docs/handoffs/`.

2. From then on:
   - `/handoff self` → write a handoff to the next agent on this same project.
   - `/handoff <sibling-slug>` → write a handoff into a sibling repo's tree (multi-repo only; sibling must be cloned alongside this one).

3. **Multi-repo distribution.** If you want all participating repos to share the same Repository map and agent workflow skills, run the script from a checkout of this collection, in (or pointing at) the repo that owns the map:

   ```sh
   bash path/to/behemotion-skills/handoff/scripts/sync.sh [SOURCE_REPO] [--dry-run]
   ```

   For each repo listed in the source's `HANDOFF.md` Repository map (found as a child `./<slug>` or a sibling `../<slug>`), the script writes a generated `HANDOFF.md` (`<SELF_SLUG>` substituted, map rows identical everywhere), creates `docs/handoffs/self/`, and installs `handoff`, `land-clean` and `deploy` into `.claude/skills/` (and `.opencode/skills/` where the target has `.opencode/`). It needs those three folders side by side, so run it from the full collection rather than a lone installed `handoff/` copy. A skill whose `SKILL.md` has the line `<!-- beheskills: local -->` on its own is left untouched.

Greenfield (new project, no docs structure) and brownfield (existing project, possibly with `docs/`) are both supported. Init only writes `HANDOFF.md` at the repo root and creates `docs/handoffs/` — it does not touch any other files.
