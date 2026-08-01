#!/usr/bin/env bash
set -uo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
MANIFEST="$REPO_ROOT/bin/manifest"

failures=0
check() {
  local label=$1 expected=$2 actual=$3
  if [ "$expected" = "$actual" ]; then
    printf 'ok   %s\n' "$label"
  else
    printf 'FAIL %s (expected %s, got %s)\n' "$label" "$expected" "$actual"
    failures=$((failures + 1))
  fi
}

work=$(mktemp -d "${TMPDIR:-/tmp}/manifest-test.XXXXXX")
trap 'rm -rf "$work"' EXIT

mkdir -p "$work/home/notes" "$work/home/.git"
printf 'alpha\n' > "$work/home/notes/a.txt"
printf 'beta\n' > "$work/home/notes/b.txt"
printf 'secret\n' > "$work/home/.git/config"

out=$("$MANIFEST" generate --root "$work/home" --out "$work/m.sha256" 2>&1)
check 'generate exits 0' 0 "$?"
check 'generate reports two entries' 'wrote 2 entries to '"$work/m.sha256" "$out"

count=$(wc -l < "$work/m.sha256" | tr -d ' ')
check 'manifest has two lines' 2 "$count"

verify=$("$MANIFEST" verify --manifest "$work/m.sha256" --root "$work/home" 2>&1)
check 'verify exits 0' 0 "$?"
check 'verify summary' 'ok 2 files' "$verify"

printf 'gamma\n' >> "$work/home/notes/a.txt"
verify=$("$MANIFEST" verify --manifest "$work/m.sha256" --root "$work/home" 2>&1)
status=$?
check 'verify detects change' 1 "$status"
check 'verify names changed file' 'changed notes/a.txt' "$(printf '%s\n' "$verify" | head -n 1)"

rm "$work/home/notes/b.txt"
verify=$("$MANIFEST" verify --manifest "$work/m.sha256" --root "$work/home" --quiet 2>&1)
status=$?
check 'verify detects missing file' 1 "$status"
check 'quiet still prints summary' '2 problem(s), 0 ok' "$verify"

list=$("$MANIFEST" list --manifest "$work/m.sha256" 2>&1)
check 'list prints both paths' 'notes/a.txt notes/b.txt' "$(printf '%s' "$list" | tr '\n' ' ' | sed 's/ $//')"

"$MANIFEST" bogus >/dev/null 2>&1
check 'unknown command exits 2' 2 "$?"

if [ "$failures" -gt 0 ]; then
  printf '%d test(s) failed\n' "$failures"
  exit 1
fi
printf 'all checks passed\n'
