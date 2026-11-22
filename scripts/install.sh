#!/usr/bin/env bash
# Install beheskills as the user-global skill set: every skill becomes a symlink
# ~/.claude/skills/<name> -> <beheskills>/<path>, so this repo is the only source.
#
# Usage: bash scripts/install.sh [--dry-run] [--target DIR]
#   --target  skills directory to manage (default ~/.claude/skills)
#
# Installs top-level skills, private/* (gitignored, homelab-only) and vendor/*.
# Per-layer skills (PER_LAYER below) are not installed globally: they matter only
# inside the BEHEMOTION harness, where sync.sh / the layer repos carry them.
# A real directory in the target is moved to <target>.bak-<date>/ before it is
# replaced; links that point into beheskills but no longer resolve are removed.
# Anything else in the target (other tools' skills) is left alone.

set -euo pipefail

PER_LAYER=(behecheck behesid)

root="$(cd "$(dirname "$0")/.." && pwd)"
target="$HOME/.claude/skills"
dry=0
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) dry=1 ;;
    --target) target="$2"; shift ;;
    *) echo "unknown argument: $1" >&2; exit 2 ;;
  esac
  shift
done

run() { if [ "$dry" -eq 1 ]; then echo "would: $*"; else "$@"; fi; }
backup="$target.bak-$(date +%Y%m%d)"
run mkdir -p "$target"

sources=()
while IFS= read -r f; do sources+=("$(dirname "$f")"); done < <(
  cd "$root" && find . -mindepth 2 -maxdepth 3 -name SKILL.md \
    -not -path './.claude/*' -not -path './.opencode/*' -not -path './docs/*' | sed 's|^\./||' | sort
)

seen=" "
for src in "${sources[@]}"; do
  name="$(basename "$src")"
  skip=0; for p in "${PER_LAYER[@]}"; do [ "$name" = "$p" ] && skip=1; done
  [ "$skip" -eq 1 ] && continue
  case "$seen" in *" $name "*) echo "ERROR: two skills named $name (second: $src)" >&2; exit 1 ;; esac
  seen="$seen$name "

  dest="$target/$name"
  want="$root/$src"
  if [ -L "$dest" ]; then
    [ "$(readlink "$dest")" = "$want" ] && { echo "ok      $name"; continue; }
    run rm "$dest"
  elif [ -e "$dest" ]; then
    run mkdir -p "$backup"
    run mv "$dest" "$backup/$name"
    echo "backup  $name -> $backup/$name"
  fi
  run ln -s "$want" "$dest"
  echo "linked  $name -> $src"
done

# stale links into this repo
for l in "$target"/*; do
  [ -L "$l" ] || continue
  case "$(readlink "$l")" in "$root"/*)
    [ -e "$l" ] || { run rm "$l"; echo "removed stale $(basename "$l")"; } ;;
  esac
done
