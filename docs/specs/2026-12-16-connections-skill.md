# Spec — `connections` skill, lock hooks, and `handoff` relying on CONNECTIONS.md

Date: 2026-12-16 · Status: draft, awaiting approval · Size: project

## Intent

`CONNECTIONS.md` is how an agent understands the relations between repos. Each repo's file
is that repo's slice of a graph: its own edges and nothing else. The handoff tooling should
produce these files and then rely on them. Today `handoff` never reads `CONNECTIONS.md`, the
template lives only in the umbrella (`BEHEMOTION/docs/templates/`), so the plugin does not
carry it, and any agent can edit the file at will, which lets the graph drift.

The user wants:

1. A new `/connections` skill that defines, checks and updates this repo's `CONNECTIONS.md`,
   one edge (`<repo>`) or the whole file at a time.
2. A **lock**: a frozen `CONNECTIONS.md` cannot be edited by an agent; a hook refuses the
   edit. **Only the user, typing the command on purpose, can unlock**. No agent can unlock,
   whatever route it tries. All changes then come from one place.
3. `handoff` relies on `CONNECTIONS.md`: every repo in a multi-repo project has a filled one.
4. **Connections are encapsulated per project.** A project is a catalogue of repos named by one
   HANDOFF.md Repository map, e.g. BEHEMOTION and KMGAIAN are two separate projects. Edges stay
   inside a project; a cross-project edge is recorded only when the user asks for it specifically.

## Goals

- Every repo listed in a project's Repository map (with at least one other repo) has a
  `CONNECTIONS.md` that follows the template. Standalone repos and `handoff self` never need one.
- An agent working in a repo can read that repo's relations from one file.
- A locked file changes only after an intentional user command.
- A handoff cites the edge it travels along, and surfaces a missing or stale edge.

## Non-goals

- **No aggregated graph.** There is no umbrella-level graph file, no whole-project command,
  and no graph assembly. A repo is not always inside an umbrella; each repo sees only its part.
- No change to the six-section structure of §11.3.
- No enforcement outside Claude Code (see Constraints).

## Anti-goals (a failure even if it works)

- An agent unlocks or edits a locked file through any of the ordinary routes: Write, Edit,
  common Bash write forms, calling the skill, or writing the grant. **Threat model (user, answer
  1a): the lock stops accidental drift, not a determined agent.** Like `git-guard` and
  `secrets-guard` it matches text, so an obfuscated shell command can get past it; this is
  recorded as a known limit, not defended with OS-level flags.
- An edge silently crosses a project boundary.
- A handoff is blocked because CONNECTIONS.md is locked or stale. Handoffs always get
  written; the connections problem is reported alongside.
- The lock becomes a chore that makes the user type three commands for a one-edge fix.

## Constraints

- The skill is generic (any multi-repo project), ships in the public `behemotion-workflow`
  plugin, and names no internal hosts. Skill bodies use plain actions, not runtime tool names.
- Hooks exist only in Claude Code. Under omp and OpenCode the lock is a convention the skill
  text asks agents to respect (recorded in `HARNESS-DIVERGENCES.md`).
- Patch-only version bumps.

## Approaches considered

- **A — new `workflow/connections` skill plus guard hooks; `handoff` calls the skill (picked
  by the user).** There is one owner for the format, `handoff` stays focused, and it fits the
  existing workflow/tools/hooks split. The cost is two skills to keep in step and two new hooks.
- B — subcommands of `handoff`. Rejected: `handoff` is already 232 lines, there would be no
  `/connections` command, and it diverges from the user's naming.
- C — skill plus a deterministic `connections.sh` that parses and checks. Deferred: the
  sections are prose-heavy, so a script checks structure, not truth. Revisit only if `update`
  proves flaky.

## Design

### 0. Projects and boundaries

- **This repo's project** = the repos in this repo's `HANDOFF.md` Repository map. That map is
  already the project's membership list (`sync.sh` distributes the same map to every member),
  so no new registry is needed.
- **A CONNECTIONS.md is required** in a repo whose map has at least one other row. It is not
  required in a repo with no HANDOFF.md or a single-row map.
- **Relations rows name only project members.** For a repo outside the map, `/connections <repo>`
  refuses, explains that it is outside the project, and records the edge only if the user
  confirms specifically that they want a cross-project edge. Such a row names the repo
  qualified by its project (`` `KMGAIAN/<repo>` ``) and carries `cross-project` in its Status cell,
  so it is visibly an exception. `update` reports any row that names a non-member and lacks
  that qualification.
- `handoff` to a target outside the map is already refused by its §2. This spec does not
  change that.

### 1. The `connections` skill (`workflow/connections/`)

Files: `SKILL.md`, and `CONNECTIONS.template.md` (the **canonical** template, moved from the
umbrella). It ships in the `behemotion-workflow` plugin and `sync.sh` installs it into every
child next to `handoff`.

Arguments (as typed by the user, `/connections <arg>`):

| Argument | Does | Writes? |
|---|---|---|
| *(none)* | Prints this repo's connections (Relations first), and lock state. | never |
| `define` | Creates `./CONNECTIONS.md` from the template, filled from the repo (README, AGENTS.md, DEPLOY.md, code, HANDOFF.md map) plus questions to the user for what the repo cannot answer. It refuses if the file exists and points to `update`. The file is created **unlocked**, filled, and the marker is added as the last step. | yes |
| `update` | Re-checks every section against the repo as it is today and fixes drift (normalises the Relations sibling cell to backticks, as the template has it). | yes |
| `<repo>` | Checks and updates the single edge with `<repo>`. Resolves `<repo>` by the same probe `handoff` uses (`./<repo>`, `../<repo>`, the parent directory whose basename is `<repo>`), and warns if `<repo>` is not in HANDOFF.md's map. When the peer is on disk, it reads the peer's CONNECTIONS.md and reports a mismatch (A says `→ B` but B lacks `← A`, or the statuses differ). It **only ever writes this repo's file**; for the peer it suggests running `/connections <this-repo>` there. When the peer is not on disk, the edge comes from code and the user. | this repo only |
| `lock` | Puts the lock marker into the file. | yes (marker) |
| `unlock` | Removes the lock marker. | yes (marker) |

**Lock marker:** the line `<!-- connections: locked -->` on its own line, directly under the
H1. Same idea as `<!-- beheskills: local -->`: it travels with the file and a single `grep -x`
checks it. A file is locked iff the marker is present.

**Invoked by an agent, not typed by the user** (e.g. from `handoff`): the skill is read-only
(*(none)*, and `<repo>` / `update` as check-and-report) and says so in its body. The one write
it may make is `define` when the file does not exist yet, which hooks allow because there is no
locked file to protect. If the file is locked, the skill reports the needed change and the exact
command for the user to type.

### 2. Who may write: the grant

A **grant** says "the user just asked for a connections change in repo R". Hooks are the only
writers of grants.

- **Created by** a `UserPromptSubmit` hook (`connections-grant.sh`) when the user's prompt
  starts with `/connections` or `/behemotion-workflow:connections` followed by `define`,
  `update`, `lock`, `unlock` or a repo name. `UserPromptSubmit` fires only on text a person
  submits, so an agent cannot trigger it.
- **Scope:** the repo root of the event's `cwd` (`git rev-parse --show-toplevel`) **and the
  event's `session_id`**. A parallel session in the same repo does not share it; subagents spawned
  inside the granted session are covered.
- **Stored** outside every repo, at `${XDG_STATE_HOME:-$HOME/.local/state}/behemotion/connections-grants/<hash of repo root realpath + session_id>`.
- **Lifetime:** every later user prompt in that session renews a live grant, so the skill can
  ask questions (each answer ends a turn) and still write. The grant expires 30 minutes after the
  last user prompt, and typing `/connections lock` deletes it once the marker is written.

The **persistent** unlocked state is the absence of the marker, not a long-lived grant:
`/connections unlock` (typed) gives a turn grant, the skill removes the marker, and the file
stays editable by anyone until the user types `/connections lock`. That is what "unlock until
lock" means.

### 3. The guard (`connections-guard.sh`, PreToolUse)

The guard runs on `Write|Edit`, on `Bash` and on `Skill`, and **denies**:

| Event | Denied when |
|---|---|
| Write / Edit on a file named `CONNECTIONS.md` | the file on disk is locked and its repo has no live grant. Creating a file that does not exist yet is allowed. |
| Write / Edit / Bash touching the grants directory | always; only hooks write grants. |
| Bash whose command names `CONNECTIONS.md` together with a write form (`>`/`>>` redirect, `tee`, `sed -i`, `perl -i`, `mv`, `cp`, `rm`, `truncate`, `python`/`node` one-liners, `git checkout --`/`restore`) | the named file is locked and no live grant exists. |
| Skill call to `connections` (or `behemotion-workflow:connections`) with argument `lock` or `unlock` | no live grant exists for the session and repo. A user-typed command always created one first, so it passes even if the runtime routes it through the Skill tool. Agent calls with other arguments pass, since the skill is read-only for agents. |

Deny messages tell the agent what to do instead: report the needed change and ask the user to
type `/connections <arg>`.

One special case is allowed: adding the marker to an unlocked file. The direction is safe (it
locks) and it is what the rollout needs. Removing the marker always needs a grant.

The guard applies to any `CONNECTIONS.md` carrying the marker, inside or outside the
BEHEMOTION checkout, because the skill is generic (any multi-repo project).

### 4. `handoff` relies on CONNECTIONS.md

Changes to `workflow/handoff/SKILL.md` and `template.md`:

- **Init flow:** in multi-repo mode only, after HANDOFF.md is written, if `./CONNECTIONS.md`
  is missing, run `connections define` (allowed: the file is absent). The report lists it.
- **Handoff flow, new step after §3 (target resolved):**
  1. For `self`, skip this step. Read `./CONNECTIONS.md`. If it is missing, ask (a) run `connections define` now, then
     continue, or (b) continue without, and say so in the report.
  2. For a non-`self` target: find the Relations row(s) naming the target, matching the
     sibling cell with or without backticks and inside comma lists. If the target is on disk,
     read its CONNECTIONS.md and find the reverse row.
- **Handoff body:** `template.md` gains a `**Relation:**` header line quoting the edge
  (direction · relation · contract · status), or `none recorded`.
- **Missing or stale edge** (no row, the two sides disagree, or the handoff obviously creates
  or changes the edge): the handoff is still written. Add an Open-questions item, and end the
  report with `Edge <self> → <target> is not recorded: run /connections <target>`. The agent
  never edits CONNECTIONS.md from inside `handoff`.

### 5. Distribution and docs

- `sync.sh`: add `connections` to `SKILLS=(…)`; per target, print `CONNECTIONS.md: locked |
  unlocked | MISSING`. It never creates or writes CONNECTIONS.md, because the content needs judgement.
- `scripts/plugins.json`: patch bumps only: `behemotion-workflow` 0.1.1 → 0.1.2,
  `behemotion-hooks` 0.1.1 → 0.1.2. Rebuild the plugins; lint must print `clean`.
- `hooks/hooks.json`: register the new hooks. `hooks/tests/run.sh`: cases for every row of
  the guard table, grant creation, renewal, expiry and session isolation.
- Umbrella (written in-tree, owner commits): `docs/templates/CONNECTIONS.template.md` becomes
  a pointer to `beheskills/workflow/connections/CONNECTIONS.template.md`; CONVENTIONS §11.3
  gains the lock marker, the canonical template location and "edited through `/connections`".
- `HARNESS-DIVERGENCES.md` (beheskills): the lock is enforced only under Claude Code; under omp
  and OpenCode it is a convention the skill text asks agents to respect.

### 6. Rollout

- The 13 existing children's files already conform. The rollout adds the marker to each
  (allowed: adding a lock) and normalises the Relations sibling cell to backticks before locking.
- The umbrella `BEHEMOTION` has the handoff skill but no CONNECTIONS.md: the user runs
  `/connections define` there (mostly Relations: umbrella ↔ each child).

## My calls (not discussed; correct any)

- The template ships in the skill as the canonical copy. BEHEMOTION-only sections (`Gateway
  (beherouter)`, port references to CONVENTIONS §7) stay in it, marked "BEHEMOTION harness
  only — delete elsewhere", so one template serves both.
- `define` creates the file unlocked and locks it last; `update` / `<repo>` keep the lock state as they found it.
- Grant: session + repo, renewed by each user prompt, expires after 30 idle minutes, stored in XDG state (reviewer #1, #4).
- A user-typed lock/unlock passes the Skill guard when a grant exists; subagents inside a granted session are covered (reviewer #5, #6).
- Agent-invoked `define` is allowed only when the file is absent.
- The skill lives in `workflow/` (a workflow skill, not a tool skill).

## Left to the builder

- The exact prompt regex, the Bash write-form detection list (best effort, extendable), the
  hash function for grant names, the wording of the deny messages, and the skill body structure
  (≤500 lines, writing-skills standard, pressure-tested).
