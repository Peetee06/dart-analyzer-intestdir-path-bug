#!/usr/bin/env bash
# Reproduces the analyzer `inTestDir` absolute-path bug.
#
# Copies this package to two locations — one with no `/test/` segment in the
# path, one nested under a directory literally named `test` — and runs
# `dart analyze` in each. The package contents are byte-identical; only the
# checkout location differs.
#
# Expected (correct) result: the warning fires in BOTH runs.
# Actual (buggy) result:     the warning fires ONLY on the clean path.
set -euo pipefail

src="$(cd "$(dirname "$0")" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

clean="$work/clean/pkg"
poisoned="$work/test/pkg"   # parent dir literally named `test`
mkdir -p "$clean" "$poisoned"
cp -r "$src/." "$clean/"
cp -r "$src/." "$poisoned/"

run() {
  local label="$1" dir="$2"
  echo "=== $label: $dir ==="
  ( cd "$dir" && dart pub get >/dev/null 2>&1 && dart analyze || true )
  echo
}

run "CLEAN PATH   (expect: 1 warning)" "$clean"
run "POISONED PATH (expect: 1 warning; BUG: 0)" "$poisoned"
