# backup-manifest

Checksum manifests for home directories: hash every file once, then re-hash
later to see what moved, changed, or vanished.

```sh
./bin/manifest generate --root "$HOME" --out "$HOME/manifest.sha256"
```
