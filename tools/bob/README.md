# Bob (vendored authoring tool)

Bob is a local 3D modeller and path tracer used here to author Night District open-world meshes. It is **not** loaded by the Godot runtime.

- Binary: `tools/bob/bob-linux-x86_64` (Bob 1.2.1, MIT). See `REVIEW.md` before replacing it.
- Language card: `SPEC.txt` (`bob spec all`).
- Rebuild game meshes:

```sh
python3 tools/bob/generate_assets.py
godot --headless --editor --import --quit
```

Manual check:

```sh
tools/bob/bob-linux-x86_64 version
tools/bob/bob-linux-x86_64 eval --scene --out /tmp/shop.glb tools/bob/scenes/minimarket_lod0.pipe
```

Godot is Y-up; Bob scripts are Z-up. GLB export converts to Y-up. `--scene` writes every named part.

Do not pipe the upstream installer into a shell from this project. If the binary is missing, copy a checksum-matched `bob-linux-x86_64` from the Bob release/`dist` folder and re-run `sha256sum -c tools/bob/SHA256SUMS` after renaming the file to match the sums file, or compare against the hash in `REVIEW.md`.
