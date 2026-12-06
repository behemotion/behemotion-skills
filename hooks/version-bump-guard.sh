#!/usr/bin/env bash
# PreToolUse · Write|Edit — patch bumps only unless the user approves (global CLAUDE.md
# "Version bumps"). A minor or major change to a version field turns into a permission
# prompt that names the bump, so approval is explicit and visible.
source "$(dirname "$0")/_lib.sh"

path="$(field '.tool_input.file_path')"
case "$(basename "$path")" in pyproject.toml|package.json|Cargo.toml|Chart.yaml|__init__.py|_version.py|version.py) ;; *) exit 0 ;; esac

# First semver-looking value on a version line: version = "1.2.3", "version": "1.2.3", version: 1.2.3
ver() { grep -Eo '(^|[^_a-z])(__)?version(__)?"?[[:space:]]*[:=][[:space:]]*"?[0-9]+\.[0-9]+\.[0-9]+' | grep -Eo '[0-9]+\.[0-9]+\.[0-9]+' | head -1; }

if [ "$(field '.tool_name')" = "Edit" ]; then
  old="$(field '.tool_input.old_string' | ver)"; new="$(field '.tool_input.new_string' | ver)"
else
  old="$( [ -f "$path" ] && ver < "$path")"; new="$(field '.tool_input.content' | ver)"
fi
[ -n "$old" ] && [ -n "$new" ] && [ "$old" != "$new" ] || exit 0

IFS=. read -r o1 o2 _ <<<"$old"; IFS=. read -r n1 n2 _ <<<"$new"
if [ "$o1" != "$n1" ] || [ "$o2" != "$n2" ]; then
  ask "Version $old → $new in $(basename "$path") is a minor/major bump. Default is patch only; approve only if you asked for this bump."
fi
exit 0
