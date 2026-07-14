#!/usr/bin/env bash
# Manifest verification helpers for bin/manifest.

manifest_verify() {
  local manifest='manifest.sha256' root='.' quiet=0
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --manifest) manifest=${2:?--manifest needs a value}; shift 2 ;;
      --root) root=${2:?--root needs a value}; shift 2 ;;
      --quiet) quiet=1; shift ;;
      --help|-h) printf 'usage: manifest verify --manifest FILE [--root DIR] [--quiet]\n'; return 0 ;;
      *) manifest_die "unknown verify flag: $1"; return 2 ;;
    esac
  done

  if [ ! -f "$manifest" ]; then
    manifest_die "no such manifest: $manifest"
    return 2
  fi

  local line expected path actual ok=0 bad=0
  while IFS= read -r line; do
    if [ -z "$line" ]; then
      continue
    fi
    expected=${line%%  *}
    path=${line#*  }
    if [ ! -f "$root/$path" ]; then
      if [ "$quiet" -eq 0 ]; then
        printf 'missing %s\n' "$path"
      fi
      bad=$((bad + 1))
      continue
    fi
    actual=$(manifest_hash "$root/$path") || return 2
    if [ "$actual" != "$expected" ]; then
      if [ "$quiet" -eq 0 ]; then
        printf 'changed %s\n' "$path"
      fi
      bad=$((bad + 1))
    else
      ok=$((ok + 1))
    fi
  done <"$manifest"

  if [ "$bad" -gt 0 ]; then
    printf '%d problem(s), %d ok\n' "$bad" "$ok"
    return 1
  fi
  printf 'ok %d files\n' "$ok"
}
