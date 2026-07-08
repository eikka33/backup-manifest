#!/usr/bin/env bash
# Manifest generation helpers for bin/manifest.

manifest_usage() {
  cat <<'USAGE'
usage: manifest <command> [options]

commands:
  generate   hash every regular file under a root and write a manifest
  verify     re-hash recorded paths and report drift
  list       print recorded paths
  help       show this text

Run 'manifest <command> --help' for per-command flags.
USAGE
}

manifest_die() {
  printf 'manifest: %s\n' "$1" >&2
  return 2
}

manifest_config_value() {
  local key=$1 file=$2 fallback=$3
  if [ ! -f "$file" ]; then
    printf '%s' "$fallback"
    return 0
  fi
  local line
  line=$(grep -E "^[[:space:]]*${key}[[:space:]]*=" "$file" | head -n 1 || true)
  if [ -z "$line" ]; then
    printf '%s' "$fallback"
    return 0
  fi
  printf '%s' "${line#*=}" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e 's/^"//' -e 's/"$//'
}

manifest_hash() {
  local file=$1
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum -- "$file" | cut -d' ' -f1
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 -- "$file" | cut -d' ' -f1
  else
    printf 'manifest: need sha256sum or shasum on PATH\n' >&2
    return 2
  fi
}

manifest_generate() {
  local root='' out='' config=''
  local -a excludes=('.git')
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --root) root=${2:?--root needs a value}; shift 2 ;;
      --out) out=${2:?--out needs a value}; shift 2 ;;
      --exclude) excludes+=("${2:?--exclude needs a value}"); shift 2 ;;
      --config) config=${2:?--config needs a value}; shift 2 ;;
      --help|-h) printf 'usage: manifest generate --root DIR --out FILE [--exclude GLOB] [--config FILE]\n'; return 0 ;;
      *) manifest_die "unknown generate flag: $1"; return 2 ;;
    esac
  done

  if [ -n "$config" ]; then
    if [ -z "$root" ]; then
      root=$(manifest_config_value default_root "$config" '.')
    fi
    if [ -z "$out" ]; then
      out=$(manifest_config_value default_out "$config" 'manifest.sha256')
    fi
  fi
  if [ -z "$root" ]; then
    root='.'
  fi
  if [ -z "$out" ]; then
    out='manifest.sha256'
  fi

  if [ ! -d "$root" ]; then
    manifest_die "not a directory: $root"
    return 2
  fi
  if ! manifest_hash "$0" >/dev/null 2>&1; then
    manifest_die 'no sha256 tool available'
    return 2
  fi

  local tmp count=0 file rel hash skip pat
  tmp=$(mktemp "${TMPDIR:-/tmp}/manifest.XXXXXX")
  while IFS= read -r -d '' file; do
    rel=${file#"$root"/}
    skip=0
    for pat in "${excludes[@]}"; do
      case "$rel" in
        *"$pat"*) skip=1 ;;
      esac
    done
    if [ "$skip" -eq 1 ]; then
      continue
    fi
    hash=$(manifest_hash "$file") || { rm -f "$tmp"; return 2; }
    printf '%s  %s\n' "$hash" "$rel" >>"$tmp"
    count=$((count + 1))
  done < <(find "$root" -type f -print0 | sort -z)
  mv -- "$tmp" "$out"
  printf 'wrote %d entries to %s\n' "$count" "$out"
}

manifest_list() {
  local manifest='manifest.sha256'
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --manifest) manifest=${2:?--manifest needs a value}; shift 2 ;;
      --help|-h) printf 'usage: manifest list --manifest FILE\n'; return 0 ;;
      *) manifest_die "unknown list flag: $1"; return 2 ;;
    esac
  done
  if [ ! -f "$manifest" ]; then
    manifest_die "no such manifest: $manifest"
    return 2
  fi
  awk '{ $1=""; sub(/^[[:space:]]+/, ""); print }' "$manifest"
}
