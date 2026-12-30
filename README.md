# backup-manifest

Checksum manifests for home directories. `generate` hashes every regular file
under a root into a single text file; `verify` re-hashes those paths later and
reports anything that changed, went missing, or came back.

## Quick start

```sh
git clone https://github.com/eikka33/backup-manifest.git
cd backup-manifest
./bin/manifest generate --root "$HOME" --out "$HOME/manifest.sha256"
./bin/manifest verify --manifest "$HOME/manifest.sha256"
```

## Commands

| Command | What it does |
| --- | --- |
| `generate` | Walk a root, hash each regular file, write `hash  path` lines |
| `verify` | Re-hash recorded paths, print drift, set exit status |
| `list` | Print the recorded paths only |
| `help` | Print usage |

## Flags

| Flag | Used by | Default | Meaning |
| --- | --- | --- | --- |
| `--root DIR` | generate, verify | `.` | Directory to walk or resolve paths against |
| `--out FILE` | generate | `manifest.sha256` | Manifest destination |
| `--exclude GLOB` | generate | `.git` | Skip relative paths containing GLOB; repeatable |
| `--manifest FILE` | verify, list | `manifest.sha256` | Manifest to read |
| `--config FILE` | generate | none | Read `default_root` and `default_out` from a TOML file |
| `--quiet` | verify | off | Suppress per-file lines, keep the summary |

## Exit codes

| Code | Meaning |
| --- | --- |
| 0 | Success, or verify found no drift |
| 1 | Verify found at least one changed or missing file |
| 2 | Bad usage, unreadable root, or unwritable output |

## Sample run

```text
$ ./bin/manifest generate --root ./notes --out notes.sha256
wrote 12 entries to notes.sha256
$ ./bin/manifest verify --manifest notes.sha256
ok 12 files
$ printf 'draft\n' >> notes/draft.md
$ ./bin/manifest verify --manifest notes.sha256
changed notes/draft.md
1 problem(s), 12 ok
```

## Configuration

`config/manifest.toml` holds the default root and output name. Flags always
win over the file, and the file is only read when `--config` points at it.

## Notes

Manifest paths are stored relative to the root, so the same manifest can be
verified against a copied tree by passing `--root`. Verification is
sequential: a home directory with tens of thousands of files takes a while,
and each problem is printed on its own line before the summary.

## Tests

```sh
./tests/test_manifest.sh
```

The suite builds a throwaway tree, generates a manifest, edits files, and
checks the verify exit codes. It needs bash plus `sha256sum` or `shasum`.
