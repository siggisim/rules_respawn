#!/usr/bin/env bash

set -euo pipefail

if [[ "${1:-}" != "target-argument" ]]; then
  echo "expected target argument, got '${1:-}'" >&2
  exit 64
fi
if [[ "${2:-}" != "rule-argument" ]]; then
  echo "expected rule argument, got '${2:-}'" >&2
  exit 64
fi
if [[ "${TARGET_ENV:-}" != "target-value" ]]; then
  echo "expected target environment" >&2
  exit 64
fi
if [[ "${RULE_ENV:-}" != "rule-value" ]]; then
  echo "expected rule environment" >&2
  exit 64
fi

state_file="${3:?a state file argument is required}"
attempt=0
if [[ -f "$state_file" ]]; then
  attempt="$(<"$state_file")"
fi
attempt=$((attempt + 1))
printf '%s\n' "$attempt" > "$state_file"
printf 'attempt %s\n' "$attempt"

if (( attempt <= ${FAILURES_BEFORE_SUCCESS:-0} )); then
  exit 23
fi
