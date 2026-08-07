#!/usr/bin/env bash

set -euo pipefail

# --- begin runfiles.bash initialization v2 ---
set -uo pipefail; set +e; f=bazel_tools/tools/bash/runfiles/runfiles.bash
# shellcheck disable=SC1090
source "${RUNFILES_DIR:-/dev/null}/$f" 2>/dev/null || \
  source "$(grep -sm1 "^$f " "${RUNFILES_MANIFEST_FILE:-/dev/null}" | cut -f2- -d' ')" 2>/dev/null || \
  source "$0.runfiles/$f" 2>/dev/null || \
  source "$(grep -sm1 "^$f " "$0.runfiles_manifest" | cut -f2- -d' ')" 2>/dev/null || \
  source "$(grep -sm1 "^$f " "$0.exe.runfiles_manifest" | cut -f2- -d' ')" 2>/dev/null || \
  { echo>&2 "ERROR: cannot find $f"; exit 1; }; f=; set -e
# --- end runfiles.bash initialization v2 ---

eventually_state="$(mktemp "${TEST_TMPDIR:-/tmp}/rules_respawn.eventually.XXXXXX")"
limited_state="$(mktemp "${TEST_TMPDIR:-/tmp}/rules_respawn.limited.XXXXXX")"
disabled_state="$(mktemp "${TEST_TMPDIR:-/tmp}/rules_respawn.disabled.XXXXXX")"
trap 'rm -f "$eventually_state" "$limited_state" "$disabled_state"' EXIT

eventually="$(rlocation rules_respawn/tests/eventually_succeeds.bash)"
eventually_output="$($eventually "$eventually_state" 2>&1)"
if [[ "$(<"$eventually_state")" != "3" ]]; then
  echo "expected three attempts, got $(<"$eventually_state")" >&2
  exit 1
fi
if [[ "$eventually_output" != *"restarting (restart 2)"* ]]; then
  echo "expected restart diagnostics, got '$eventually_output'" >&2
  exit 1
fi

limited="$(rlocation rules_respawn/tests/limited_restarts.bash)"
set +e
limited_output="$($limited "$limited_state" 2>&1)"
limited_status=$?
set -e
if [[ "$limited_status" != "23" ]]; then
  echo "expected status 23, got $limited_status: '$limited_output'" >&2
  exit 1
fi
if [[ "$(<"$limited_state")" != "3" ]]; then
  echo "expected one initial run and two restarts, got $(<"$limited_state")" >&2
  exit 1
fi
if [[ "$limited_output" == *"rules_respawn:"* ]]; then
  echo "expected restart diagnostics to be disabled, got '$limited_output'" >&2
  exit 1
fi

disabled="$(rlocation rules_respawn/tests/restarts_disabled.bash)"
set +e
disabled_output="$($disabled "$disabled_state" 2>&1)"
disabled_status=$?
set -e
if [[ "$disabled_status" != "23" ]]; then
  echo "expected status 23 with restarts disabled, got $disabled_status: '$disabled_output'" >&2
  exit 1
fi
if [[ "$(<"$disabled_state")" != "1" ]]; then
  echo "expected one attempt with restarts disabled, got $(<"$disabled_state")" >&2
  exit 1
fi
