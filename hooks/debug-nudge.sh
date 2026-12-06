#!/usr/bin/env bash
# PostToolUseFailure · Bash — global CLAUDE.md: "on any bug, failing test, build/CI failure …
# invoke debugging-systematically before changing any code." When a test, build, lint or
# conformance command fails, remind Claude at the exact moment, not just at session start.
source "$(dirname "$0")/_lib.sh"

c="$(field '.tool_input.command')"
printf '%s' "$c" | grep -Eq '(pytest|npm (run )?test|pnpm (run )?test|vitest|jest|cargo (test|build)|go test|just (test|check|build)|make( |$)|tsc|ruff|mypy|beheaxi conformance|lint-skills\.sh|podman build|helm (lint|template))' || exit 0

context PostToolUseFailure "A test/build/lint command just failed. Before changing any code, use skill debugging-systematically: read the full error, reproduce it, and state the root cause. No fix without a stated root cause (global CLAUDE.md)."
