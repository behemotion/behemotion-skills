#!/usr/bin/env bash
# Build the Claude Code plugin bundles from the canonical skill folders: a plugin with
# "dir": "<set>" ships every <set>/<skill>/ (workflow/, tools/); a plugin marked
# "hooks": true ships hooks/.
#
# Usage: bash scripts/build-plugins.sh            # (re)write plugins/ and .claude-plugin/marketplace.json
#        bash scripts/build-plugins.sh --check    # exit 1 if they differ from a fresh build
#
# Source of truth: scripts/plugins.json (plugin names, versions, skill-set folders) plus the
# skill folders, LICENSE and NOTICE.md. A skill's folder decides its bundle. Never edit plugins/ by hand.
# Each plugins/<name>/ is self-contained for Anthropic's plugin directory: real copies
# (no symlinks), LICENSE, NOTICE.md, a README, and .claude-plugin/plugin.json.
# Release rule: bump a plugin's patch version in plugins.json whenever its skills change —
# installed copies only update when the version changes.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
spec="$root/scripts/plugins.json"
check=0; [ "${1:-}" = "--check" ] && check=1

# Directory limits (claude.com/docs/plugins/pre-submission-checklist): text files under
# 256 KiB, at most 512 files per plugin, no symlinks, no binaries other than images/fonts.
MAX_FILE_BYTES=262144
MAX_FILES=512

command -v jq >/dev/null || { echo "build-plugins: jq is required (brew install jq / apt install jq)" >&2; exit 2; }
command -v rsync >/dev/null || { echo "build-plugins: rsync is required" >&2; exit 2; }

out="$(mktemp -d)"; trap 'rm -rf "$out"' EXIT
errors=0; shipped=" "
fail() { echo "build-plugins: $*" >&2; errors=$((errors + 1)); }

for i in $(seq 0 $(( $(jq '.plugins | length' "$spec") - 1 ))); do
  p() { jq -r ".plugins[$i].$1" "$spec"; }
  name="$(p name)"; dir="$out/plugins/$name"
  mkdir -p "$dir/.claude-plugin"

  rows=""; set_dir="$(p dir)"
  if [ "$set_dir" != "null" ]; then
    [ -d "$root/$set_dir" ] || fail "$name: skill-set folder '$set_dir/' does not exist"
  fi
  for f in $( [ "$set_dir" != "null" ] && cd "$root" && ls -d "$set_dir"/*/SKILL.md 2>/dev/null | sort ); do
    src="$(dirname "$f")"; s="$(basename "$src")"
    case "$shipped" in *" $s "*) fail "$name: skill '$s' is shipped by another plugin too"; continue ;; esac
    shipped="$shipped$s "
    mkdir -p "$dir/skills"; rsync -a --exclude='.DS_Store' "$root/$src/" "$dir/skills/$s/"
    desc="$(awk '/^description:/{sub(/^description:[ ]*/,""); print; exit}' "$root/$src/SKILL.md")"
    rows="$rows| \`$s\` | ${desc%%. Use when*}. |"$'\n'
  done

  # A hooks plugin carries the top-level hooks/ folder (hooks.json + scripts), minus its tests.
  if [ "$(p hooks)" = "true" ]; then
    rsync -a --exclude='.DS_Store' --exclude='tests/' "$root/hooks/" "$dir/hooks/"
    rows="$rows| hooks | See [hooks/README.md](hooks/README.md) for each hook, its rule and its scope. |"$'\n'
  fi
  [ -n "$rows" ] || fail "$name: no skills and no hooks"

  cp "$root/LICENSE" "$root/NOTICE.md" "$dir/"
  jq --argjson i "$i" '{
      name: .plugins[$i].name, version: .plugins[$i].version,
      description: .plugins[$i].description,
      author: .author, homepage: .homepage, repository: .repository,
      license: .license, keywords: .plugins[$i].keywords
    }' "$spec" > "$dir/.claude-plugin/plugin.json"

  src_where="the canonical folders"
  [ "$set_dir" != "null" ] && src_where="\`$set_dir/<skill>/\`"
  [ "$(p hooks)" = "true" ] && src_where="\`hooks/\`"
  cat > "$dir/README.md" <<EOF
# $name

$(p intro)

Generated from the canonical skill folders of [behemotion-skills]($(jq -r .homepage "$spec")) by \`scripts/build-plugins.sh\` — edit $src_where there, not this copy.

## Install

\`\`\`
/plugin marketplace add behemotion/behemotion-skills
/plugin install $name@behemotion-skills
\`\`\`

Skills are namespaced as \`/$name:<skill>\`.

## Contents

| Part | What it does |
|---|---|
$rows
## Licence

MIT — see [LICENSE](LICENSE). Third-party attributions: [NOTICE.md](NOTICE.md).
EOF

  # Directory file rules
  [ -z "$(find "$dir" -type l)" ] || fail "$name: contains symlinks: $(find "$dir" -type l | sed "s#$dir/##" | tr '\n' ' ')"
  n="$(find "$dir" -type f | wc -l | tr -d ' ')"; [ "$n" -le $MAX_FILES ] || fail "$name: $n files (max $MAX_FILES)"
  while IFS= read -r f; do fail "$name: ${f#$dir/} is over $MAX_FILE_BYTES bytes"; done < <(find "$dir" -type f -size +"${MAX_FILE_BYTES}c")
  while IFS= read -r f; do fail "$name: ${f#$dir/} is a binary type the directory holds for review"; done < <(find "$dir" -type f \( -iname '*.pdf' -o -iname '*.zip' -o -iname '*.ico' -o -iname '*.exe' -o -iname '*.so' -o -iname '*.dylib' -o -iname '*.jar' \))
done

jq '{
    "$schema": "https://anthropic.com/claude-code/marketplace.schema.json",
    name: .marketplace.name, description: .marketplace.description, owner: .marketplace.owner,
    plugins: [ .plugins[] | { name, source: ("./plugins/" + .name), description, version, license: "MIT", keywords } ]
  }' "$spec" > "$out/marketplace.json"

[ "$errors" -eq 0 ] || { echo "build-plugins: $errors error(s); nothing written" >&2; exit 1; }

if [ "$check" -eq 1 ]; then
  drift="$(diff -rq "$out/plugins" "$root/plugins" 2>&1; diff -q "$out/marketplace.json" "$root/.claude-plugin/marketplace.json" 2>&1)" || true
  [ -z "$drift" ] && { echo "plugins: in sync"; exit 0; }
  echo "plugins: out of date — run: bash scripts/build-plugins.sh" >&2; echo "$drift" >&2; exit 1
fi

rm -rf "$root/plugins"; mkdir -p "$root/.claude-plugin"
cp -R "$out/plugins" "$root/plugins"
cp "$out/marketplace.json" "$root/.claude-plugin/marketplace.json"
echo "built: $(jq -r '[.plugins[] | "\(.name) \(.version)"] | join(", ")' "$spec")"
