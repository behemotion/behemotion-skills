#!/usr/bin/env bash
# Find the test file that creates an unwanted file or directory.
# Runs each matching test file alone, from the current directory (the project root),
# and stops at the first one after which the path exists.
#
# Usage: find-polluter.sh <path_to_check> <test_glob>
#   e.g. find-polluter.sh '.git' 'src/**/*.test.ts'
# Env:   TEST_CMD  command that runs one test file (default: "npm test")
# Exit:  0 = no polluter found, 1 = polluter found, 2 = usage error

set -uo pipefail

if [ $# -ne 2 ]; then
  echo "Usage: $0 <path_to_check> <test_glob>" >&2
  echo "Example: $0 '.git' 'src/**/*.test.ts'" >&2
  exit 2
fi

check_path="$1"
pattern="${2#./}"
test_cmd="${TEST_CMD:-npm test}"

# find -path cannot match '**/' against zero directories, so also try the pattern
# with '**/' removed to cover files directly under the base directory.
files=()
while IFS= read -r f; do files+=("$f"); done < <(
  find . \( -path "./$pattern" -o -path "./${pattern//\*\*\//}" \) -type f | sort -u
)
total=${#files[@]}
if [ "$total" -eq 0 ]; then echo "No test files match: $pattern" >&2; exit 2; fi

echo "Looking for the test that creates: $check_path"
echo "Pattern: $pattern ($total files), runner: $test_cmd"
[ -e "$check_path" ] && echo "Warning: $check_path already exists; files are skipped until it is removed."

count=0
for f in "${files[@]}"; do
  count=$((count + 1))
  if [ -e "$check_path" ]; then
    echo "[$count/$total] skipped (path already present): $f"
    continue
  fi
  echo "[$count/$total] $f"
  # shellcheck disable=SC2086  # TEST_CMD is intentionally word-split
  $test_cmd "$f" >/dev/null 2>&1 || true
  if [ -e "$check_path" ]; then
    echo
    echo "FOUND POLLUTER: $f"
    ls -la "$check_path"
    echo "Investigate: $test_cmd $f"
    exit 1
  fi
done

echo
echo "No polluter found."
exit 0
