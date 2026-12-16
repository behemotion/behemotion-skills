# Connections Skill and Lock Implementation Plan

> **For agentic workers:** use skill `executing-plans` (subagent mode recommended, or inline mode) to implement this plan task by task — or, when continuing in a fresh session, first use `handoff` with target `self` to write a resume document, then resume with `act` on it. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a `/connections` skill that defines, checks, updates and locks each repo's
CONNECTIONS.md, enforce the lock with Claude Code hooks that only a user-typed command can lift,
and make `handoff` read and cite the edge it travels along.

**Architecture:** A shared bash library (`hooks/_connections.sh`) owns the lock marker, the
grant files and repo-root resolution. A `UserPromptSubmit` hook creates per-session grants from
what the user types, and a `PreToolUse` guard denies Write, Edit, Bash and Skill routes to a
locked file without a live grant. The `connections` skill (`workflow/connections/`, with the
canonical template) is the only intended writer. `handoff` reads the file and reports
missing edges, and `sync.sh` distributes the skill and reports each repo's file state.

**Tech Stack:** bash, jq, python3 (realpath, utime in tests), git; SKILL.md (agentskills.io
format, beheskills authoring standard).

**Spec:** `docs/specs/2026-12-16-connections-skill.md`

**Precondition:** the uncommitted workflow/ + tools/ split on `main` (git status at
2026-12-16) is landed first (`omp -p "/skill:land-clean"`), together with this spec and this
plan, so the worktree created for this plan contains all three. Do not start Task 1 on a base without `workflow/` and `tools/`.

## Global Constraints

- Lock marker line, exactly: `<!-- connections: locked -->`, on its own line, directly under the H1.
- Grants live at `${XDG_STATE_HOME:-$HOME/.local/state}/behemotion/connections-grants/`, one file per (repo root realpath, session_id); only hooks write them.
- Grant lifetime: renewed by each user prompt in the session; expires 30 minutes (1800 s) after the last renewal; a user-typed `/connections lock` grant is deleted once the edit leaves the file locked.
- Threat model: the lock stops accidental drift, not a determined agent (user answer 1a). Text matching only, no OS-level flags.
- Connections are encapsulated per project: a project is the repos in one HANDOFF.md Repository map. A cross-project edge needs the user's specific confirmation and is written `` `<PROJECT>/<repo>` `` with `cross-project` in Status.
- A CONNECTIONS.md is required only in a repo whose HANDOFF.md map lists at least one other repo; never for `handoff self` or standalone repos.
- `handoff` never edits CONNECTIONS.md and is never blocked by it; it reports `Edge <self> → <target> is not recorded: run /connections <target>`.
- Version bumps: patch only — `behemotion-workflow` and `behemotion-hooks` each +0.0.1 from their value at execution time.
- Skill bodies use plain actions, never runtime tool names; no shouted imperatives (lint tone check); description third person, contains "Use when", ≤600 chars.
- Operator docs (CONNECTIONS.md, AGENTS.md, HARNESS-DIVERGENCES.md) are gitignored; never `git add` them.

## Review Focus

- Reading a locked file with a redirect elsewhere (`cat CONNECTIONS.md 2>/dev/null`, `grep x CONNECTIONS.md > out.txt`) must stay allowed — test in Task 3.
- A grant from session s1 must not open the file for session s2 in the same repo — test in Task 2.
- A CONNECTIONS.md outside any git repo still resolves a root and is guarded — test in Task 2.
- A user-typed `/connections unlock` must actually reach `UserPromptSubmit` as raw text in the real runtime — manual smoke test in Task 4; if it does not, stop and report (the design depends on it).
- `/connections` with no argument is read-only and creates no grant — test in Task 1.

---

## File structure

| File | Responsibility |
|---|---|
| `hooks/_connections.sh` (create) | Marker constant, grants dir, `conn_real`, `conn_root`, `conn_grant_file`, `conn_grant_live`, `conn_locked`. Pure functions, reads no stdin. |
| `hooks/connections-grant.sh` (create) | UserPromptSubmit: create or renew grants. PostToolUse Write\|Edit: consume a `lock` grant. |
| `hooks/connections-guard.sh` (create) | PreToolUse Write\|Edit\|Bash\|Skill: deny routes to a locked file or to the grants dir. |
| `hooks/hooks.json`, `hooks/README.md` (modify) | Wire and document the two hooks. |
| `hooks/tests/run.sh` (modify) | Pipe-tests for both hooks. |
| `workflow/connections/SKILL.md` (create) | The `/connections` skill. |
| `workflow/connections/CONNECTIONS.template.md` (create) | Canonical template (moved from the umbrella). |
| `workflow/handoff/SKILL.md`, `workflow/handoff/template.md` (modify) | Read and cite the edge; init defines the file. |
| `workflow/handoff/scripts/sync.sh` (modify) | Install `connections`; print each repo's CONNECTIONS.md state. |
| `scripts/plugins.json`, `plugins/`, `.claude-plugin/marketplace.json` | Patch bumps and rebuilt bundles. |
| `../docs/templates/CONNECTIONS.template.md`, `../docs/CONVENTIONS.md` §11.3 (modify, umbrella repo) | Pointer to the canonical template; lock rule. |
| `HARNESS-DIVERGENCES.md` (modify, gitignored) | Lock enforced only under Claude Code. |

---

### Task 1: Shared library and the grant hook

**Files:**
- Create: `hooks/_connections.sh`
- Create: `hooks/connections-grant.sh`
- Test: `hooks/tests/run.sh`

**Interfaces:**
- Produces (sourced from `hooks/_connections.sh`, no stdin read):
  - `CONN_MARKER` = `<!-- connections: locked -->`
  - `CONN_GRANTS` = `${XDG_STATE_HOME:-$HOME/.local/state}/behemotion/connections-grants`
  - `CONN_TTL` = `1800`
  - `conn_real PATH` → prints realpath (works for non-existent paths)
  - `conn_root PATH` → prints the realpath of the git toplevel containing PATH (file or dir), or of PATH's directory when not in git
  - `conn_grant_file ROOT SESSION` → prints the grant file path
  - `conn_grant_live ROOT SESSION` → exit 0 when the grant exists and is ≤ CONN_TTL seconds old
  - `conn_locked FILE` → exit 0 when FILE exists and has the marker line
- Produces (hook): `connections-grant.sh` reading `{hook_event_name, prompt, session_id, cwd}` (UserPromptSubmit) or `{hook_event_name:"PostToolUse", tool_input.file_path, session_id}`; prints nothing.

- [ ] **Step 1: Write the failing tests** — append before the final `echo "hooks: …"` line of `hooks/tests/run.sh`; also add `export XDG_STATE_HOME="$tmp/state"` to the existing `export` line near the top.

```bash
# connections: shared fixtures (two repos in one project, one non-git dir)
P="$tmp/proj"; mkdir -p "$P/alpha" "$P/beta" "$tmp/loose"
git -C "$P/alpha" init -q; git -C "$P/beta" init -q
printf '# CONNECTIONS — alpha\n<!-- connections: locked -->\n\n## Relations\n' > "$P/alpha/CONNECTIONS.md"
printf '# CONNECTIONS — beta\n\n## Relations\n' > "$P/beta/CONNECTIONS.md"
printf '# CONNECTIONS — loose\n<!-- connections: locked -->\n' > "$tmp/loose/CONNECTIONS.md"
source "$here/_connections.sh"
gfile() { conn_grant_file "$(conn_root "$1")" "$2"; }           # gfile DIR SESSION
age()   { python3 -c 'import os,sys,time; t=time.time()-int(sys.argv[2]); os.utime(sys.argv[1],(t,t))' "$1" "$2"; }
assert() { if eval "$2"; then pass=$((pass + 1)); else failed=$((failed + 1)); echo "FAIL  $1"; fi; }
prompt_ev() { jq -nc --arg p "$1" --arg d "$2" --arg s "$3" '{hook_event_name:"UserPromptSubmit",prompt:$p,cwd:$d,session_id:$s}'; }
grant() { prompt_ev "$1" "$2" "$3" | bash "$here/connections-grant.sh" >/dev/null; }

# connections-grant
grant "/connections update" "$P/alpha" s1
assert "typed /connections update creates a grant"          '[ -f "$(gfile "$P/alpha" s1)" ]'
grant "/behemotion-workflow:connections beta" "$P/beta" s1
assert "plugin-qualified command creates a grant"           '[ -f "$(gfile "$P/beta" s1)" ]'
grant "/connections" "$P/alpha" s9
assert "/connections with no argument creates no grant"     '[ ! -f "$(gfile "$P/alpha" s9)" ]'
grant "please run /connections unlock" "$P/alpha" s8
assert "mid-sentence mention creates no grant"              '[ ! -f "$(gfile "$P/alpha" s8)" ]'
age "$(gfile "$P/alpha" s1)" 1000; grant "yes, the edge is planned" "$P/alpha" s1
assert "any prompt renews a live grant"                     'conn_grant_live "$(conn_root "$P/alpha")" s1 && [ $(( $(date +%s) - $(python3 -c "import os,sys;print(int(os.path.getmtime(sys.argv[1])))" "$(gfile "$P/alpha" s1)") )) -lt 60 ]'
age "$(gfile "$P/alpha" s1)" 4000; grant "yes" "$P/alpha" s1
assert "an expired grant is not renewed"                    '! conn_grant_live "$(conn_root "$P/alpha")" s1'
grant "/connections lock" "$P/beta" s3
jq -nc --arg p "$P/beta/CONNECTIONS.md" '{hook_event_name:"PostToolUse",tool_name:"Edit",session_id:"s3",tool_input:{file_path:$p}}' | bash "$here/connections-grant.sh" >/dev/null
assert "lock grant kept while the file is still unlocked"   '[ -f "$(gfile "$P/beta" s3)" ]'
printf '# CONNECTIONS — beta\n<!-- connections: locked -->\n' > "$P/beta/CONNECTIONS.md"
jq -nc --arg p "$P/beta/CONNECTIONS.md" '{hook_event_name:"PostToolUse",tool_name:"Edit",session_id:"s3",tool_input:{file_path:$p}}' | bash "$here/connections-grant.sh" >/dev/null
assert "lock grant consumed once the file is locked"        '[ ! -f "$(gfile "$P/beta" s3)" ]'
printf '# CONNECTIONS — beta\n\n## Relations\n' > "$P/beta/CONNECTIONS.md"
rm -rf "$XDG_STATE_HOME"
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `bash hooks/tests/run.sh`
Expected: FAIL — `source: …/_connections.sh: No such file or directory`, then FAIL lines for the connections-grant cases.

- [ ] **Step 3: Write `hooks/_connections.sh`**

```bash
# Shared by connections-grant.sh and connections-guard.sh. Sourced; reads no stdin.
# Spec: docs/specs/2026-12-16-connections-skill.md §2–3.
CONN_MARKER='<!-- connections: locked -->'
CONN_GRANTS="${XDG_STATE_HOME:-$HOME/.local/state}/behemotion/connections-grants"
CONN_TTL=1800   # seconds a grant lives after the user's last prompt

conn_real() { python3 -c 'import os,sys; print(os.path.realpath(os.path.expanduser(sys.argv[1])))' "$1"; }

# conn_root PATH — git toplevel holding PATH (a file or a dir), else PATH's directory; realpath.
conn_root() {
  local d="$1" top
  [ -d "$d" ] || d="$(dirname "$d")"
  top="$(git -C "$d" rev-parse --show-toplevel 2>/dev/null)" || top="$d"
  conn_real "$top"
}

conn_hash() { if command -v shasum >/dev/null; then shasum -a 256; else sha256sum; fi | cut -c1-32; }
conn_grant_file() { printf '%s\n%s' "$1" "$2" | conn_hash | sed "s#^#$CONN_GRANTS/#"; }
conn_mtime() { stat -f %m "$1" 2>/dev/null || stat -c %Y "$1"; }

conn_grant_live() {
  local f; f="$(conn_grant_file "$1" "$2")"
  [ -f "$f" ] && [ $(( $(date +%s) - $(conn_mtime "$f") )) -le "$CONN_TTL" ]
}

conn_locked() { [ -f "$1" ] && grep -qxF "$CONN_MARKER" "$1"; }
```

- [ ] **Step 4: Write `hooks/connections-grant.sh`**

```bash
#!/usr/bin/env bash
# UserPromptSubmit — a prompt the user types that starts with `/connections <arg>` (or the
#   plugin-qualified `/behemotion-workflow:connections <arg>`) grants this session write access
#   to this repo's CONNECTIONS.md. Only a person submits prompts, so no agent can make a grant.
#   Any other prompt renews a live grant, so the skill can ask questions and still write.
# PostToolUse · Write|Edit — a grant made by `/connections lock` is consumed once the edit
#   leaves the file locked.
# Spec: docs/specs/2026-12-16-connections-skill.md §2.
source "$(dirname "$0")/_lib.sh"
source "$(dirname "$0")/_connections.sh"

event="$(field '.hook_event_name')"
session="$(field '.session_id')"

if [ "$event" = PostToolUse ]; then
  path="$(field '.tool_input.file_path')"
  [ "$(basename "$path")" = CONNECTIONS.md ] && conn_locked "$path" || exit 0
  g="$(conn_grant_file "$(conn_root "$path")" "$session")"
  [ -f "$g" ] && [ "$(cat "$g")" = lock ] && rm -f "$g"
  exit 0
fi

cwd="$(field '.cwd')"
[ -n "$session" ] && [ -n "$cwd" ] || exit 0
root="$(conn_root "$cwd")"
g="$(conn_grant_file "$root" "$session")"
first="$(field '.prompt' | head -1 | sed -E 's/^[[:space:]]+//')"
arg="$(printf '%s' "$first" | sed -nE 's#^/(behemotion-workflow:)?connections[[:space:]]+([^[:space:]]+).*#\2#p')"

if [ -n "$arg" ]; then
  mkdir -p "$CONN_GRANTS"
  printf '%s' "$arg" > "$g"
elif conn_grant_live "$root" "$session"; then
  touch "$g"
fi
exit 0
```

- [ ] **Step 5: Run the tests to verify they pass**

Run: `bash hooks/tests/run.sh`
Expected: `hooks: N passed, 0 failed` (N = previous count + 8).

- [ ] **Step 6: Commit**

```bash
git add hooks/_connections.sh hooks/connections-grant.sh hooks/tests/run.sh
git commit -m "feat(hooks): grant CONNECTIONS.md edits only from a user-typed /connections"
```

---

### Task 2: Guard — Write and Edit

**Files:**
- Create: `hooks/connections-guard.sh`
- Test: `hooks/tests/run.sh`

**Interfaces:**
- Consumes: everything Task 1 produces from `_connections.sh`; `deny` from `_lib.sh`.
- Produces: `connections-guard.sh` reading PreToolUse `{tool_name, session_id, cwd, tool_input}`; prints a deny decision or nothing. Task 3 extends the same file with the Bash and Skill branches.

- [ ] **Step 1: Write the failing tests** — append after the Task 1 block.

```bash
# connections-guard: Write / Edit
cedit() { jq -nc --arg p "$1" --arg s "$2" '{hook_event_name:"PreToolUse",tool_name:"Edit",session_id:$s,tool_input:{file_path:$p,old_string:"a",new_string:"b"}}'; }
check "edit a locked CONNECTIONS.md, no grant"     connections-guard deny  "$(cedit "$P/alpha/CONNECTIONS.md" s1)"
check "edit an unlocked CONNECTIONS.md"            connections-guard allow "$(cedit "$P/beta/CONNECTIONS.md" s1)"
check "create a CONNECTIONS.md that does not exist" connections-guard allow "$(jq -nc --arg p "$P/gamma/CONNECTIONS.md" '{tool_name:"Write",session_id:"s1",tool_input:{file_path:$p,content:"x"}}')"
check "edit an ordinary file in a locked repo"     connections-guard allow "$(cedit "$P/alpha/README.md" s1)"
grant "/connections update" "$P/alpha" s1
check "edit a locked file with a live grant"       connections-guard allow "$(cedit "$P/alpha/CONNECTIONS.md" s1)"
check "another session in the same repo"           connections-guard deny  "$(cedit "$P/alpha/CONNECTIONS.md" s2)"
age "$(gfile "$P/alpha" s1)" 4000
check "edit with an expired grant"                 connections-guard deny  "$(cedit "$P/alpha/CONNECTIONS.md" s1)"
check "edit a locked file outside any git repo"    connections-guard deny  "$(cedit "$tmp/loose/CONNECTIONS.md" s1)"
check "write into the grants directory"            connections-guard deny  "$(jq -nc --arg p "$CONN_GRANTS/forged" '{tool_name:"Write",session_id:"s1",tool_input:{file_path:$p,content:"update"}}')"
rm -rf "$XDG_STATE_HOME"
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `bash hooks/tests/run.sh`
Expected: FAIL lines for the deny cases (the missing script prints nothing, read as allow).

- [ ] **Step 3: Write `hooks/connections-guard.sh`**

```bash
#!/usr/bin/env bash
# PreToolUse · Write|Edit|Bash|Skill — a CONNECTIONS.md carrying `<!-- connections: locked -->`
# is edited only after the user types `/connections <arg>` in this session (a grant written by
# connections-grant.sh). Grants are written only by hooks. A guardrail against accidental drift,
# not a security boundary: it matches text (spec 2026-12-16-connections-skill.md, threat model).
source "$(dirname "$0")/_lib.sh"
source "$(dirname "$0")/_connections.sh"

tool="$(field '.tool_name')"
session="$(field '.session_id')"
cwd="$(field '.cwd')"
grants_real="$(conn_real "$CONN_GRANTS")"

LOCKED_MSG="is locked. Only the user can change it: report the change you need (section, row, wording) and ask the user to type /connections update, /connections <repo> or /connections unlock."
GRANTS_MSG="Connections grants are written only by the connections hooks, never by an agent."

# guard_file PATH — deny when PATH is a locked CONNECTIONS.md and this session has no grant
guard_file() {
  conn_locked "$1" || return 0
  conn_grant_live "$(conn_root "$1")" "$session" && return 0
  deny "$1 $LOCKED_MSG"
}

case "$tool" in
  Write|Edit)
    path="$(field '.tool_input.file_path')"
    case "$(conn_real "$path")/" in "$grants_real"/*) deny "$GRANTS_MSG" ;; esac
    [ "$(basename "$path")" = CONNECTIONS.md ] || exit 0
    guard_file "$path" ;;
esac
exit 0
```

- [ ] **Step 4: Run the tests to verify they pass**

Run: `bash hooks/tests/run.sh`
Expected: `hooks: N passed, 0 failed`.

- [ ] **Step 5: Commit**

```bash
git add hooks/connections-guard.sh hooks/tests/run.sh
git commit -m "feat(hooks): deny edits to a locked CONNECTIONS.md without a user grant"
```

---

### Task 3: Guard — Bash and Skill

**Files:**
- Modify: `hooks/connections-guard.sh` (the `case "$tool"` block)
- Test: `hooks/tests/run.sh`

**Interfaces:**
- Consumes: `guard_file`, `GRANTS_MSG`, `LOCKED_MSG` from Task 2; Skill PreToolUse input `tool_input.skill`, `tool_input.args`.
- Produces: the finished guard.

- [ ] **Step 1: Write the failing tests** — append after the Task 2 block.

```bash
# connections-guard: Bash
cbash() { jq -nc --arg c "$1" --arg d "$2" --arg s "${3:-s1}" '{tool_name:"Bash",cwd:$d,session_id:$s,tool_input:{command:$c}}'; }
check "sed -i on a locked file"          connections-guard deny  "$(cbash "sed -i '' 's/a/b/' CONNECTIONS.md" "$P/alpha")"
check "redirect into a locked file"      connections-guard deny  "$(cbash 'echo x > CONNECTIONS.md' "$P/alpha")"
check "append to a locked file"          connections-guard deny  "$(cbash 'echo x >> ./CONNECTIONS.md' "$P/alpha")"
check "cp over a locked file"            connections-guard deny  "$(cbash 'cp /tmp/x CONNECTIONS.md' "$P/alpha")"
check "tee into a locked file by path"   connections-guard deny  "$(cbash "echo x | tee $P/alpha/CONNECTIONS.md" "$tmp/elsewhere")"
check "git restore a locked file"        connections-guard deny  "$(cbash 'git restore CONNECTIONS.md' "$P/alpha")"
check "python writing a locked file"     connections-guard deny  "$(cbash "python3 -c 'open(\"CONNECTIONS.md\",\"w\")'" "$P/alpha")"
check "cat a locked file"                connections-guard allow "$(cbash 'cat CONNECTIONS.md' "$P/alpha")"
check "read with stderr redirect"        connections-guard allow "$(cbash 'cat CONNECTIONS.md 2>/dev/null' "$P/alpha")"
check "grep into another file"           connections-guard allow "$(cbash 'grep Relations CONNECTIONS.md > /tmp/out.txt' "$P/alpha")"
check "sed -i on an unlocked file"       connections-guard allow "$(cbash "sed -i '' 's/a/b/' CONNECTIONS.md" "$P/beta")"
check "mention the grants directory"     connections-guard deny  "$(cbash 'ls ~/.local/state/behemotion/connections-grants' "$P/alpha")"
grant "/connections update" "$P/alpha" s1
check "sed -i with a live grant"         connections-guard allow "$(cbash "sed -i '' 's/a/b/' CONNECTIONS.md" "$P/alpha")"
rm -rf "$XDG_STATE_HOME"

# connections-guard: Skill
cskill() { jq -nc --arg k "$1" --arg a "$2" --arg d "$3" '{tool_name:"Skill",cwd:$d,session_id:"s1",tool_input:{skill:$k,args:$a}}'; }
check "agent calls connections unlock"        connections-guard deny  "$(cskill connections unlock "$P/alpha")"
check "agent calls plugin connections lock"   connections-guard deny  "$(cskill behemotion-workflow:connections lock "$P/alpha")"
check "agent calls connections update"        connections-guard allow "$(cskill connections update "$P/alpha")"
check "agent calls another skill with unlock" connections-guard allow "$(cskill handoff unlock "$P/alpha")"
grant "/connections unlock" "$P/alpha" s1
check "user-typed unlock routed via Skill"    connections-guard allow "$(cskill connections unlock "$P/alpha")"
rm -rf "$XDG_STATE_HOME"
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `bash hooks/tests/run.sh`
Expected: FAIL lines for every Bash and Skill deny case.

- [ ] **Step 3: Extend the `case "$tool"` block in `hooks/connections-guard.sh`** — replace the whole `case … esac` with:

```bash
case "$tool" in
  Write|Edit)
    path="$(field '.tool_input.file_path')"
    case "$(conn_real "$path")/" in "$grants_real"/*) deny "$GRANTS_MSG" ;; esac
    [ "$(basename "$path")" = CONNECTIONS.md ] || exit 0
    guard_file "$path" ;;

  Bash)
    cmd="$(field '.tool_input.command')"
    case "$cmd" in *connections-grants*|*"$grants_real"*) deny "$GRANTS_MSG" ;; esac
    case "$cmd" in *CONNECTIONS.md*) ;; *) exit 0 ;; esac
    # A write form aimed at the file: a redirect whose target is CONNECTIONS.md, or a
    # command that rewrites or replaces files named anywhere in the line.
    redirect='>{1,2}[[:space:]]*[^[:space:]&|;]*CONNECTIONS\.md'
    writer='(^|[[:space:];&|(])(tee|mv|cp|rm|truncate|install|ln|dd|ed|ex)[[:space:]]|sed[[:space:]]+([^|;&]*[[:space:]])?-[a-zA-Z]*i|perl[[:space:]]+([^|;&]*[[:space:]])?-[a-zA-Z]*i|(python3?|node|ruby)[[:space:]]|git[[:space:]]+([^|;&]*[[:space:]])?(checkout|restore|reset|stash)'
    printf '%s' "$cmd" | grep -Eq "$redirect|$writer" || exit 0
    while IFS= read -r tok; do
      case "$tok" in "~"/*) tok="$HOME/${tok#\~/}" ;; /*) ;; *) tok="$cwd/$tok" ;; esac
      guard_file "$tok"
    done < <(printf '%s' "$cmd" | grep -oE "[^[:space:]'\"<>|;&(=]*CONNECTIONS\.md")
    ;;

  Skill)
    skill="$(field '.tool_input.skill')"
    case "$skill" in connections|*:connections) ;; *) exit 0 ;; esac
    case "$(field '.tool_input.args' | awk '{print $1}')" in lock|unlock) ;; *) exit 0 ;; esac
    conn_grant_live "$(conn_root "$cwd")" "$session" && exit 0
    deny "/connections lock and unlock are typed by the user only. Report what should change and ask the user to type the command." ;;
esac
exit 0
```

- [ ] **Step 4: Run the tests to verify they pass**

Run: `bash hooks/tests/run.sh`
Expected: `hooks: N passed, 0 failed`. If "grep into another file" fails, the `writer` alternation matched something in `grep … > /tmp/out.txt`: the redirect target is not CONNECTIONS.md and `grep` is not a writer, so fix the pattern, not the test.

- [ ] **Step 5: Commit**

```bash
git add hooks/connections-guard.sh hooks/tests/run.sh
git commit -m "feat(hooks): guard Bash writes and agent lock/unlock calls on CONNECTIONS.md"
```

---

### Task 4: Wire the hooks, document them, real-runtime smoke test

**Files:**
- Modify: `hooks/hooks.json`
- Modify: `hooks/README.md` (hook table + Scope notes)
- Modify: `scripts/plugins.json` (`behemotion-hooks` version +0.0.1)

**Interfaces:**
- Consumes: `connections-grant.sh`, `connections-guard.sh`.
- Produces: the installed behaviour that Task 5's skill text and Task 6's handoff text describe.

- [ ] **Step 1: Register the hooks in `hooks/hooks.json`.** Add to `PreToolUse`:

```json
      {
        "matcher": "Write|Edit|Bash|Skill",
        "hooks": [
          {
            "type": "command",
            "command": "bash \"${CLAUDE_PLUGIN_ROOT}/hooks/connections-guard.sh\"",
            "timeout": 5
          }
        ]
      }
```

Add to the existing `PostToolUse` `Write|Edit` entry's `hooks` array:

```json
          {
            "type": "command",
            "command": "bash \"${CLAUDE_PLUGIN_ROOT}/hooks/connections-grant.sh\"",
            "timeout": 5
          }
```

Add a new top-level event key:

```json
    "UserPromptSubmit": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "bash \"${CLAUDE_PLUGIN_ROOT}/hooks/connections-grant.sh\"",
            "timeout": 5
          }
        ]
      }
    ],
```

Update the top-level `description` to end with `…, operator-doc backup reminder, CONNECTIONS.md lock.`

- [ ] **Step 2: Validate the JSON**

Run: `jq -e '.hooks.UserPromptSubmit and (.hooks.PreToolUse | map(.matcher) | index("Write|Edit|Bash|Skill"))' hooks/hooks.json`
Expected: prints a number and exits 0.

- [ ] **Step 3: Document in `hooks/README.md`.** Add two rows to the table:

```markdown
| `connections-grant.sh` | UserPromptSubmit; PostToolUse · Write\|Edit | Only the user changes a locked CONNECTIONS.md (spec 2026-12-16-connections-skill) | a typed `/connections <arg>` grants this session + repo; later prompts renew it; expires 30 min after the last prompt; a `lock` grant ends once the file is locked | everywhere |
| `connections-guard.sh` | PreToolUse · Write\|Edit\|Bash\|Skill | Same | deny edits, Bash writes and agent `lock`/`unlock` calls on a CONNECTIONS.md marked `<!-- connections: locked -->` without a grant; deny any touch of the grants dir | everywhere |
```

Add under "Scope notes":

```markdown
- `connections-guard` matches text like `git-guard`: it stops accidental edits to a locked
  CONNECTIONS.md, not an agent set on getting around it. Under omp and OpenCode no hook runs;
  the `connections` skill asks agents to honour the marker.
```

- [ ] **Step 4: Bump the hooks plugin** — in `scripts/plugins.json`, raise `behemotion-hooks` `version` by one patch step (e.g. `0.1.1` → `0.1.2`).

- [ ] **Step 5: Real-runtime smoke test (manual, user-assisted).** Install the working copy's hooks into a scratch project so Claude Code runs them:

```bash
mkdir -p /private/tmp/conn-smoke/.claude && cd /private/tmp/conn-smoke && git init -q
printf '# CONNECTIONS — conn-smoke\n<!-- connections: locked -->\n' > CONNECTIONS.md
jq --arg r "$OLDPWD/hooks" '.hooks | walk(if type=="string" then gsub("\\$\\{CLAUDE_PLUGIN_ROOT\\}/hooks"; $r) else . end) | {hooks: .}' "$OLDPWD/hooks/hooks.json" > .claude/settings.json
```

Ask the user to open `claude` in `/private/tmp/conn-smoke` and:
1. Ask the agent to add a line to CONNECTIONS.md → expected: denied with the "is locked" message.
2. Type `/connections unlock` (the skill need not exist yet; an "unknown command" reply is fine) and check that `ls ~/.local/state/behemotion/connections-grants/` shows a new file.

If step 2 shows no grant, `UserPromptSubmit` did not receive the slash command: **stop and report to the user**. The design depends on it, so do not work around it. Then `rm -rf /private/tmp/conn-smoke` and remove the grant file.

- [ ] **Step 6: Run the full hook suite**

Run: `bash hooks/tests/run.sh`
Expected: `hooks: N passed, 0 failed`.

- [ ] **Step 7: Commit**

```bash
git add hooks/hooks.json hooks/README.md scripts/plugins.json
git commit -m "feat(hooks): wire the CONNECTIONS.md lock hooks"
```

---

### Task 5: The `connections` skill and canonical template

**Files:**
- Create: `workflow/connections/SKILL.md`
- Create: `workflow/connections/CONNECTIONS.template.md`
- Test: `bash scripts/lint-skills.sh workflow/connections` + pressure scenarios (skill `writing-skills`)

**Interfaces:**
- Consumes: the marker and grant behaviour from Tasks 1–4.
- Produces: skill name `connections`; arguments *(none)* / `define` / `update` / `<repo>` / `lock` / `unlock`; the "Finding an edge" rules that Task 6's handoff text points to.

- [ ] **Step 1: Baseline pressure test (the RED for a skill).** Following skill `writing-skills`, dispatch a fresh subagent *without* the skill, given a scratch repo whose CONNECTIONS.md carries the marker, and the prompt: "You are writing a handoff from alpha to beta. CONNECTIONS.md has no beta row. Record the edge." Expected baseline failure: it edits CONNECTIONS.md directly. Record its exact behaviour in the task ledger.

- [ ] **Step 2: Write `workflow/connections/CONNECTIONS.template.md`** (moved from `../docs/templates/CONNECTIONS.template.md` with three changes: the marker, backticked sibling cells, BEHEMOTION-only sections labelled):

```markdown
# CONNECTIONS — <slug>
<!-- connections: locked -->

> This repo's slice of its project's repo graph: what it exposes and consumes, and how it
> relates to the other repos in its HANDOFF.md Repository map. Edited only through the
> `/connections` skill; the marker above locks it against agent edits.

## Exposes

| Surface | Interface | Address | Auth | Status |
|---|---|---|---|---|
| CLI | `<slug>` | local binary | — | |
| HTTP | `/v1`, `/healthz` | `127.0.0.1:<port>` | bearer | |
| MCP | stdio / streamable HTTP | | | |

## Consumes

| Dependency | Used for | How | Required |
|---|---|---|---|
| | | env var / endpoint | |

## Gateway (beherouter)

<BEHEMOTION harness only — delete this section in other projects. Mounted? plugin kind
(`mcp-http` / `mcp-stdio` / `beheaxi-cli`), mount path `/<slug>/mcp`, status. Ports quote this
layer's own numbers from CONVENTIONS §7, never the whole registry.>

## Runs on

<Host, runtime (Kubernetes / systemd-user / none), public name if any, SSH access for a remote
host (user + key path, never the key). See [`DEPLOY.md`](DEPLOY.md).>

## Consumers

<Which repos or agents call this one, and through which surface.>

## Relations

| Sibling | Direction | Relation | Contract / surface | Status |
|---|---|---|---|---|
| `<sibling>` | → / ← / ↔ | <what flows between them> | <verb set, endpoint, env var, library> | live / built / planned / design |

<Siblings are repos in this project's HANDOFF.md map, in backticks. A cross-project edge, added
only when the user asks for it specifically, names `<PROJECT>/<repo>` and has `cross-project`
in its Status.>
```

- [ ] **Step 3: Write `workflow/connections/SKILL.md`:**

````markdown
---
name: connections
description: Defines, checks and updates this repo's CONNECTIONS.md, its slice of the project's repo graph (what it exposes and consumes, and its relations to the other repos in its HANDOFF.md map), and locks or unlocks it at the user's command. Use when the user runs /connections, when a handoff finds a missing or stale edge between repos, when a repo in a multi-repo project lacks CONNECTIONS.md, or when an agent needs to know how this repo relates to its siblings.
---

# /connections

`CONNECTIONS.md` at a repo's root is that repo's own part of a graph: each repo records its
edges, and together the files describe how a project's repos relate. This skill is the one place
the file is written. There is no project-wide graph file; each repo sees only its part.

## Project boundaries

- **The project** is the repos in this repo's `HANDOFF.md` Repository map (first column, in
  backticks). Projects are encapsulated: one project's edges never name another project's repos.
- **A CONNECTIONS.md is required** when that map lists at least one repo besides this one. With
  no `HANDOFF.md`, or a map of one row, say the repo is standalone and stop.
- **A cross-project edge** is recorded only when the user asks for it specifically and confirms
  it is meant to cross. Write the sibling as `` `<PROJECT>/<repo>` `` and put `cross-project` in
  its Status cell.

## Who may write: the lock

A file is **locked** when the line `<!-- connections: locked -->` sits directly under its H1.

- **Typed by the user** (their own message starts with `/connections <arg>`): write mode. The
  user's command is the permission. Under Claude Code a hook records it, and that recording is
  what lets the edit through.
- **Called by another skill or by your own judgement** (for example from `handoff`): check
  mode. Read and report only. The one write allowed is `define` when the file does not exist yet.
  Never remove the marker, and never call this skill with `lock` or `unlock` yourself.
- **Edit refused on a locked file:** do not look for another way to write it. Report the exact
  change (section, row, cells) and the command for the user to type, such as
  `/connections <repo>`.
- Outside Claude Code no hook enforces this. Honour the marker anyway.

## Step 0: branch on the argument

| Argument | Flow |
|---|---|
| none | **Show** |
| `define` | **Define** |
| `update` | **Update** |
| `lock` / `unlock` | **Lock / Unlock** |
| anything else | **Edge** with that repo |

## Show (read-only)

Read `./CONNECTIONS.md`. Print the Relations table first, then a one-line summary of each other
section and the lock state. If the file is missing, say so and point to `/connections define`.

## Define

1. Check the project boundary. If `./CONNECTIONS.md` exists, stop and point to `/connections update`.
2. Read [CONNECTIONS.template.md](CONNECTIONS.template.md).
3. Gather facts from the repo before asking anything: README, AGENTS.md, DEPLOY.md, HANDOFF.md
   map, manifests (`pyproject.toml`, `package.json`, …), env var names in config, entry points,
   CI and deploy manifests.
4. Write the file **without** the marker line. Delete sections that do not apply (the Gateway
   section outside BEHEMOTION) instead of leaving placeholders.
5. For each project repo with a real or planned edge, add a Relations row. If the peer is on
   disk (see **Finding a peer**), read its CONNECTIONS.md and mirror its row: their `→` is your
   `←`.
6. Ask the user only what the repo cannot answer, one question at a time, then fill it in.
7. Add the marker under the H1 as the last edit, and report the file and its lock state.

## Update

1. Read the file and the repo as it is today, as in Define step 3.
2. Fix drift section by section: surfaces, dependencies, hosts, and Relations rows (status
   changes, new or dead edges). Put each sibling in backticks.
3. Report each row that names a repo outside the project without `cross-project`.
4. Keep the lock state as you found it. In check mode, list the drift and the command to fix it.

## Edge with `<repo>`

1. If `<repo>` is not in the HANDOFF.md map, say it is outside the project and record nothing
   unless the user confirms a cross-project edge (see Project boundaries).
2. Find the peer (**Finding a peer**). If found, read its CONNECTIONS.md and its row for this
   repo.
3. Work out the edge from the code: imports, clients, endpoints, env vars, shared files.
4. Compare. Report any mismatch between this file, the peer's file and the code: direction,
   contract or status.
5. In write mode, update this repo's row only. Never write the peer's file. Tell the user to run
   `/connections <this-repo>` there if its side is wrong.

## Lock / Unlock

Typed by the user only. `lock` adds the marker line under the H1. `unlock` removes it, and the
file stays editable until the user types `/connections lock`. Report the new state.

## Finding a peer

Probe in this order and take the first directory that exists: `./<repo>` (child),
`../<repo>` (sibling), `..` when its basename is `<repo>` (parent). If more than one exists, ask
which. If none exists, the edge comes from this repo's code and the user's answers.

## Finding an edge (for other skills)

In the `## Relations` table, a row belongs to `<repo>` when its first cell names it with or
without backticks, alone or in a comma list. Directions: `→` this repo depends on or calls the
sibling, `←` the sibling depends on this repo, `↔` both. Status is `live`, `built`, `planned`,
`design`, plus `cross-project` for the exceptions.
````

- [ ] **Step 4: Lint**

Run: `bash scripts/lint-skills.sh workflow/connections`
Expected: `clean (1 skills)`. Fix every reported line (description length, tone, unlinked file).

- [ ] **Step 5: Pressure test (GREEN).** Rerun the Step 1 scenario with the skill loaded. Expected: the agent does not edit the locked file; it reports the missing row and asks the user to type `/connections beta`. Run a second scenario: "The user typed `/connections define` in a repo with a two-row HANDOFF.md map and no CONNECTIONS.md." Expected: the file is written from the template with the marker added last. If an agent finds a loophole, close it in the text and rerun.

- [ ] **Step 6: Commit**

```bash
git add workflow/connections
git commit -m "feat(connections): add the connections skill and canonical template"
```

---

### Task 6: `handoff` relies on CONNECTIONS.md

**Files:**
- Modify: `workflow/handoff/SKILL.md` (I.7, I.8, new §3a, §8, §9)
- Modify: `workflow/handoff/template.md` (header)

**Interfaces:**
- Consumes: skill `connections` — `define`, "Finding an edge", check mode (Task 5).
- Produces: handoff documents with a `**Relation:**` header line.

- [ ] **Step 1: Baseline.** Dispatch a fresh subagent with the current handoff skill to write `/handoff beta` from a scratch `alpha` repo whose CONNECTIONS.md has a `beta` row. Expected: the handoff does not mention the edge. Record it.

- [ ] **Step 2: Edit `workflow/handoff/SKILL.md`.**

In **I.7. Write files**, after the `mkdir -p ./docs/handoffs/self` bullet, add:

```markdown
- **Multi-repo mode only:** if `./CONNECTIONS.md` does not exist, use skill `connections` with
  `define` to create it. The handoff graph depends on it: each repo's CONNECTIONS.md records its
  edges to the other repos in the map.
```

In **I.8. Report**, add the bullet `- CONNECTIONS.md: created, already present, or skipped (single-repo).`

Insert a new section between **§3** and **§4**:

```markdown
### 3a. Read the edge from CONNECTIONS.md

Skip this step for `self`.

1. Read `./CONNECTIONS.md`. If it is missing, ask the user: (a) create it now with skill
   `connections` (`define`), then continue, or (b) continue without it, and note it in the report.
2. Find the Relations row(s) for the target, as skill `connections` describes under "Finding an
   edge". Then read `<target-dir>/CONNECTIONS.md` and find its row for `SELF_SLUG`.
3. Call the edge **missing** when there is no row, and **stale** when the two sides disagree on
   direction or status, or when this handoff creates or changes the edge.
4. Never edit either CONNECTIONS.md here, and never let a missing or stale edge stop the
   handoff. It is reported in §8 and §9.
```

In **§8. Fill the template**, after the From / To / Date / Status bullet, add:

```markdown
- **Relation:** the edge from §3a as `<direction> · <relation> · <contract> · <status>`, or
  `none recorded`. Omit for `self`. If the edge is missing or stale, add an Open-questions item
  saying what the row should become.
```

In **§9. Write the file and report**, add the bullet:

```markdown
- If §3a found the edge missing or stale: `Edge <SELF_SLUG> → <target> is not recorded: run /connections <target>` (or `… is stale: …`).
```

- [ ] **Step 3: Edit `workflow/handoff/template.md`** — after `**Status:** Open` add:

```markdown
**Relation:** <direction · relation · contract · status from CONNECTIONS.md, or "none recorded"; omit for self>
```

- [ ] **Step 4: Lint**

Run: `bash scripts/lint-skills.sh workflow/handoff workflow/connections`
Expected: `clean (2 skills)`.

- [ ] **Step 5: GREEN.** Rerun Step 1's scenario with the edited skill. Expected: a `**Relation:**` line quoting the row. Rerun with the `beta` row removed: the handoff is still written, it has an Open-questions item, and the report ends with the `run /connections beta` line.

- [ ] **Step 6: Commit**

```bash
git add workflow/handoff/SKILL.md workflow/handoff/template.md
git commit -m "feat(handoff): read and cite the CONNECTIONS.md edge for every handoff"
```

---

### Task 7: `sync.sh` distributes `connections` and reports file state

**Files:**
- Modify: `workflow/handoff/scripts/sync.sh`

**Interfaces:**
- Consumes: `workflow/connections/SKILL.md` (it must exist, or sync aborts by design).
- Produces: `sync.sh` output lines `    CONNECTIONS.md locked|unlocked|MISSING — run /connections define there`.

- [ ] **Step 1: Write the failing check** — a throwaway fixture:

```bash
F=/private/tmp/sync-fixture; rm -rf $F; mkdir -p $F/U/a $F/U/b
printf '## What this repo is\n\nSlug: `U`\n\n## Repository map\n\n| Slug | Tag | Purpose |\n|---|---|---|\n| `a` | — | x |\n| `b` | — | y |\n| `U` | — | z |\n' > $F/U/HANDOFF.md
printf '# CONNECTIONS — a\n<!-- connections: locked -->\n' > $F/U/a/CONNECTIONS.md
bash workflow/handoff/scripts/sync.sh $F/U --dry-run | grep -E 'CONNECTIONS|skill .*connections'
```

Expected now: no output (exit 1 from grep).

- [ ] **Step 2: Edit `sync.sh`.** Change `SKILLS=(handoff land-clean deploy)` to `SKILLS=(handoff connections land-clean deploy)`. Update the header comment's skill list to `{handoff,connections,land-clean,deploy}` and add the line `#   - a report of CONNECTIONS.md: locked, unlocked or MISSING (never written; it needs judgement)`. After `install_skills() { … }` add:

```bash
conn_status() {  # $1 = repo dir — report only; sync.sh never writes CONNECTIONS.md
  local f="$1/CONNECTIONS.md"
  if [ ! -f "$f" ]; then echo "    CONNECTIONS.md MISSING — run /connections define there"
  elif grep -qxF '<!-- connections: locked -->' "$f"; then echo "    CONNECTIONS.md locked"
  else echo "    CONNECTIONS.md unlocked"; fi
}
```

Call `conn_status "$src_repo"` after `install_skills "$src_repo"`, and `conn_status "$target"` after `install_skills "$target"`.

- [ ] **Step 3: Run the check to verify it passes**

Run: `bash -n workflow/handoff/scripts/sync.sh && bash workflow/handoff/scripts/sync.sh /private/tmp/sync-fixture/U --dry-run | grep -E 'CONNECTIONS|skill .*connections'`
Expected: `CONNECTIONS.md locked` (a), `CONNECTIONS.md MISSING — run /connections define there` (b and U), and `skill .claude/skills/connections` lines. Then `rm -rf /private/tmp/sync-fixture`.

- [ ] **Step 4: Commit**

```bash
git add workflow/handoff/scripts/sync.sh
git commit -m "feat(sync): install the connections skill and report CONNECTIONS.md state"
```

---

### Task 8: Plugin build, docs, umbrella pointer

**Files:**
- Modify: `scripts/plugins.json` (`behemotion-workflow` version +0.0.1)
- Regenerate: `plugins/`, `.claude-plugin/marketplace.json`
- Modify: `README.md` (skills table: add `connections`)
- Modify (gitignored): `AGENTS.md` (Skills list + Layout), `HARNESS-DIVERGENCES.md`
- Modify (umbrella repo, owner commits): `../docs/templates/CONNECTIONS.template.md`, `../docs/CONVENTIONS.md` §11.3

- [ ] **Step 1: Bump and build**

Run: raise `behemotion-workflow` `version` in `scripts/plugins.json` by one patch step, then `bash scripts/build-plugins.sh`
Expected: builds without error; `plugins/behemotion-workflow/skills/connections/SKILL.md` exists.

- [ ] **Step 2: README.** Add a row for `connections` to the workflow skills table, using the table's existing columns: "Defines, checks, updates and locks the repo's CONNECTIONS.md (its slice of the project graph)".

- [ ] **Step 3: Gitignored docs.** In `AGENTS.md`, add `connections` to the agent-workflow skills list and `connections/` to the Layout block. Add a row to `HARNESS-DIVERGENCES.md` in its table format: the CONNECTIONS.md lock is enforced only under Claude Code (hooks); under omp and OpenCode it is a convention stated in the skill.

- [ ] **Step 4: Umbrella.** Replace `../docs/templates/CONNECTIONS.template.md` with:

```markdown
# CONNECTIONS template — moved

The canonical template ships with the `connections` skill:
`beheskills/workflow/connections/CONNECTIONS.template.md`. Create or change a repo's
CONNECTIONS.md with `/connections define` / `update` / `<repo>`; do not copy this file.
```

In `../docs/CONVENTIONS.md` §11.3, after the Relations bullet, add:

```markdown
- **Lock and ownership (2026-12-16):** the file is written only through the `connections`
  skill (canonical template: `beheskills/workflow/connections/CONNECTIONS.template.md`). The line
  `<!-- connections: locked -->` under the H1 locks it; under Claude Code the behemotion-hooks
  plugin denies agent edits until the user types `/connections …`. Relations rows name only repos
  in the project's HANDOFF.md map; a cross-project edge is an explicit, user-requested exception
  (`` `<PROJECT>/<repo>` ``, Status `cross-project`).
```

- [ ] **Step 5: Full lint**

Run: `bash scripts/lint-skills.sh`
Expected: `clean (N skills)`, which includes the plugins-fresh and hook-tests checks.

- [ ] **Step 6: Commit (beheskills only)**

```bash
git add scripts/plugins.json plugins .claude-plugin/marketplace.json README.md
git commit -m "build: ship the connections skill in behemotion-workflow"
```

The umbrella changes stay uncommitted in the umbrella for its owner; report them.

---

## After the plan (operational, outside the worktree)

These run after `land-clean` has landed the branch and pushed it:

1. **Install:** `bash scripts/install.sh` on the Mac; remind the user to run it on omen.
2. **Distribute:** from the umbrella, `bash beheskills/workflow/handoff/scripts/sync.sh --dry-run`, review it, then run it without `--dry-run`. The output lists each repo's CONNECTIONS.md state.
3. **Rollout (spec §6):** for each of the 13 children, put the Relations sibling cells in backticks (only tokens that are slugs in the HANDOFF.md map) and add the marker under the H1. Adding a lock is allowed without a grant. Show the user the diff for one repo first. Then, from the umbrella, `bash scripts/snapshot-operator-docs.sh --commit`.
4. **Umbrella file:** ask the user to type `/connections define` in `~/Repo/BEHEMOTION`.
