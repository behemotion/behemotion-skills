#!/usr/bin/env bash
# Install beheskills on this machine — the one command per machine.
#
#   Claude Code  ← the plugins behemotion-workflow + behemotion-hooks from the
#                  behemotion-skills marketplace (GitHub), user scope.
#   ~/.claude/skills/<name> → symlinks for skills no plugin ships: private/* (gitignored,
#                  homelab-only) and vendor/*. Claude Code, omp and opencode all read it.
#   ~/.agents/skills/<name> → symlinks for the plugin-shipped skills, so omp, opencode and
#                  other runtimes keep them. Claude Code does not read this folder, so it
#                  never sees a skill twice.
#
# Usage: bash scripts/install.sh [--dry-run] [--no-plugins]
#   --no-plugins  no plugins: every skill is symlinked into ~/.claude/skills (for a
#                 machine without the claude CLI, or to work on skills live)
#
# Per-layer skills (behecheck, behesid) are not installed globally: they matter only inside
# the BEHEMOTION harness, where sync.sh / the layer repos carry them.
# A real directory in a target is moved to <target>.bak-<date>/ before it is replaced;
# links into beheskills that are stale or belong in the other folder are removed.
# Anything else in the targets (other tools' skills) is left alone.

set -euo pipefail

MARKETPLACE_SRC="behemotion/behemotion-skills"   # GitHub repo holding .claude-plugin/marketplace.json
MARKETPLACE="behemotion-skills"
PLUGINS=(behemotion-workflow behemotion-hooks)   # behemotion-layers stays out (per-layer, see above)
PER_LAYER=(behecheck behesid)

root="$(cd "$(dirname "$0")/.." && pwd)"
claude_dir="$HOME/.claude/skills"
agents_dir="$HOME/.agents/skills"
dry=0; plugins=1
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) dry=1 ;;
    --no-plugins) plugins=0 ;;
    *) echo "unknown argument: $1" >&2; exit 2 ;;
  esac
  shift
done
if [ "$plugins" -eq 1 ] && ! command -v claude >/dev/null; then
  echo "install: no claude CLI on PATH — falling back to --no-plugins" >&2; plugins=0
fi

run() { if [ "$dry" -eq 1 ]; then echo "would: $*"; else "$@"; fi; }

# Skills the installed plugins ship (from the plugin spec).
shipped=" "
if [ "$plugins" -eq 1 ]; then
  for p in "${PLUGINS[@]}"; do
    for s in $(jq -r --arg p "$p" '.plugins[] | select(.name == $p) | .skills[]?' "$root/scripts/plugins.json"); do
      shipped="$shipped$s "
    done
  done
fi

# link TARGET_DIR NAME SRC — make TARGET_DIR/NAME a symlink to SRC
link() {
  local dest="$1/$2" want="$3"
  if [ -L "$dest" ]; then
    [ "$(readlink "$dest")" = "$want" ] && { echo "ok      $1/$2"; return; }
    run rm "$dest"
  elif [ -e "$dest" ]; then
    run mkdir -p "$1.bak-$(date +%Y%m%d)"
    run mv "$dest" "$1.bak-$(date +%Y%m%d)/$2"
    echo "backup  $dest -> $1.bak-$(date +%Y%m%d)/$2"
  fi
  run ln -s "$want" "$dest"
  echo "linked  $1/$2 -> ${want#$root/}"
}

# unlink TARGET_DIR NAME — remove TARGET_DIR/NAME if it is a link into this repo
unlink_ours() {
  local l="$1/$2"
  [ -L "$l" ] || return 0
  case "$(readlink "$l")" in "$root"/*) run rm "$l"; echo "removed $l" ;; esac
}

run mkdir -p "$claude_dir" "$agents_dir"

sources=()
while IFS= read -r f; do sources+=("$(dirname "$f")"); done < <(
  cd "$root" && find . -mindepth 2 -maxdepth 3 -name SKILL.md \
    -not -path './.claude/*' -not -path './.opencode/*' -not -path './docs/*' -not -path './plugins/*' \
    | sed 's|^\./||' | sort
)

seen=" "
for src in "${sources[@]}"; do
  name="$(basename "$src")"
  skip=0; for p in "${PER_LAYER[@]}"; do [ "$name" = "$p" ] && skip=1; done
  [ "$skip" -eq 1 ] && continue
  case "$seen" in *" $name "*) echo "ERROR: two skills named $name (second: $src)" >&2; exit 1 ;; esac
  seen="$seen$name "

  case "$shipped" in
    *" $name "*) unlink_ours "$claude_dir" "$name"; link "$agents_dir" "$name" "$root/$src" ;;
    *)           unlink_ours "$agents_dir" "$name"; link "$claude_dir" "$name" "$root/$src" ;;
  esac
done

# stale links into this repo
for d in "$claude_dir" "$agents_dir"; do
  for l in "$d"/*; do
    [ -L "$l" ] || continue
    case "$(readlink "$l")" in "$root"/*)
      [ -e "$l" ] || { run rm "$l"; echo "removed stale $l"; } ;;
    esac
  done
done

[ "$plugins" -eq 1 ] || exit 0

# Plugins: add or refresh the marketplace, install the plugins, update them to the latest version.
if claude plugin marketplace list 2>/dev/null | grep -q "$MARKETPLACE"; then
  run claude plugin marketplace update "$MARKETPLACE"
else
  run claude plugin marketplace add "$MARKETPLACE_SRC"
fi
for p in "${PLUGINS[@]}"; do
  if claude plugin list 2>/dev/null | grep -q "$p@$MARKETPLACE"; then
    run claude plugin update "$p@$MARKETPLACE"
  else
    run claude plugin install "$p@$MARKETPLACE" --scope user
  fi
done
echo "plugins: ${PLUGINS[*]} — restart Claude Code sessions to load changes"
