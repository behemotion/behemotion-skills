#!/usr/bin/env bash
# PreToolUse · Read|Bash — keep key material out of the transcript. Commands may *use* a
# secret (export X=$(cat key), ssh -i key) but not print it into context.
# Covers the remotelab per-repo keys (~/Srv/hostkey/remotelab/keys/<slug>_ed25519,
# docs/TEST-HOST.md), the behetask API key, and .env files.
source "$(dirname "$0")/_lib.sh"

secret_re='(_ed25519|_rsa|_ecdsa|/id_[a-z0-9]+)$|/\.env(\.[a-z]+)?$|behetask-key$|\.pem$'

case "$(field '.tool_name')" in
  Read)
    p="$(field '.tool_input.file_path')"
    printf '%s' "$p" | grep -Eq "$secret_re" && ! printf '%s' "$p" | grep -q '\.pub$' \
      && deny "$p holds secret material; reading it would put the secret in the transcript. Use it by path (ssh -i, \$(cat …) inside a command) instead."
    ;;
  Bash)
    c="$(field '.tool_input.command')"
    # A dump command whose argument is a secret file, not wrapped in $( ) substitution.
    printf '%s' "$c" | grep -Eq '(^|[;&|] *)(cat|less|more|head|tail|bat|xxd|base64|strings) [^;&|$()]*((_ed25519|_rsa|_ecdsa)( |$)|/\.env( |$)|behetask-key( |$)|\.pem( |$))' \
      && deny "That command would print secret material into the transcript. Use the file by path, or load it into a variable without echoing it."
    ;;
esac
exit 0
