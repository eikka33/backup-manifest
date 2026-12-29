#!/usr/bin/env bash
set -uo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
MANIFEST="$REPO_ROOT/bin/manifest"

work=$(mktemp -d "${TMPDIR:-/tmp}/manifest-exclude.XXXXXX")
trap 'rm -rf "$work"' EXIT

mkdir -p "$work/root/keep" "$work/root/.git" "$work/root/cache"
printf 'one\n' > "$work/root/keep/a.txt"
printf 'two\n' > "$work/root/.git/config"
printf 'three\n' > "$work/root/cache/b.tmp"

if ! "$MANIFEST" generate --root "$work/root" --out "$work/m.sha256" --exclude '.git' --exclude 'cache' >/dev/null; then
  printf 'generate failed\n'
  exit 1
fi

paths=$("$MANIFEST" list --manifest "$work/m.sha256")
if [ "$paths" != 'keep/a.txt' ]; then
  printf 'unexpected entries: %s\n' "$paths"
  exit 1
fi
printf 'exclude globs ok\n'
