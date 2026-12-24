# Bob sanity review (vendored 1.2.1)

Source: https://github.com/Bndrwe/bob at `95f457187c69bf40772d079a3ca7f1fc7989b084` (Bob 1.2.1).
The owner asked to install this tool for open-world authoring. It was unvetted at kickoff; this note records the check done before any execution.

## What was inspected
- Cloned the public repo and read `README.md`, `LICENSE` (MIT), `src/cli.rt`, `tools/install.sh`, MCP/live helpers, and `dist/SHA256SUMS`.
- Did **not** run `curl | sh` or `tools/install.sh`. The installer downloads from GitHub, writes into `~/.local/bin` and `~/.claude/skills`, and can start Docker. That is normal installer behaviour, not something this game should run automatically.
- SHA-256 of `dist/bob-linux-x86_64` matched `SHA256SUMS`:
  `6f06ef63aec412fdbe7cf381b4dbfe95427f47051e67f36fe069ea12d1b300d8`
- Binary: ELF 64-bit static-pie, ~1.15 MB, stripped. `strings` showed the project URL, 3MF XML namespaces, CLI help, and modelling language text. No curl/wget, no credential harvesting, no `/bin/sh` dropper strings.
- `src/*.rt` IO lives in `cli.rt` (files, stdout). No `std::net` / TCP usage in the modeller sources.
- Optional extras (`tools/mcp/bob-mcp.py`, `tools/live/bob-live.py`) open a **local** HTTP/MCP server. Those were not vendored and are not required to author meshes.

## Decision
The Linux binary is a local modeller/exporter. It was executed only as `bob version`, `bob spec`, and `bob eval` to write GLB/PNG under this repo. No install script was run.

## Godot fit
Bob exports GLB, OBJ, STL, and 3MF. GLB is the Godot path. Bob GLBs have no TEXCOORD_0; `glb_uv.py` can add box-projected UVs if a later pass needs photo textures. Runtime materials in this project currently use the GLB base colours.
