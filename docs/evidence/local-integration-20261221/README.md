# Local integration audit — PRUEBA

Base: `8afdc76468766c8b60c45930e6326ee46dcc2a5b`, branch `dot/v930-visual-integration`.

No new character source or 36-bone animation implementation was found in the local source search. This clone and the downloaded `minimarket-dot.bundle` contain the same branch tip; there are no other local branches, worktrees or stashes. The existing playable hero has **16 bones**, not 36. This commit does not claim to deliver the missing characters.

Included: previously untracked Godot script/shader UID sidecars, a repeatable real-gameplay capture script, and its [4-second GIF](gameplay.gif). No production gameplay, world, HUD, shop or camera code was changed. No APK was built.

Local Redot rewrites of project settings and import metadata were backed up to `C:/Users/Angelo/.codex/storage-management/checkpoints/minimarket-20261221/editor-before.patch`, then the original tracked configuration was restored. Generated CSV translation artifacts were retained in that checkpoint instead of adding an unintended game translation.

## Executed verification

Engine: Godot 4.8 stable `6b1d9928d`.

- Editor import: first pass reimported incompatible Redot cache resources; second pass had no ERROR or SCRIPT ERROR entries.
- `v930_hero_rig_chain_smoke.gd`: exit 0; 16 joints, reload true, maximum grip drift 0.00000095553514. Shutdown reported 6 leaked objects and 2 resources still in use.
- `v930_hero_articulation_smoke.gd`: exit 0; 16 bones, weighted mesh, covered/animated limbs, movement, aim and fire all true.
- `v930_roster_contract_smoke.gd`: exit 0; 20 accepted combinations, solo default true. Shutdown reported 2 leaked objects.
- `local_gameplay_capture.gd`: native Vulkan Mobile renderer; actual Title -> Play; movement true, 4 shots, 40 rendered frames. Display-timeout override warning only. GIF assembled at 10 fps from those frames; no scene or camera substitution.

Commands: `godot --headless --path . --fixed-fps 60 --script res://tests/<test>.gd` for the three smoke tests; omit `--headless` for `local_gameplay_capture.gd` and pass `-- <output-directory>`.

Logs and raw frames remain in the checkpoint directory above. Android/device, full regression suite and 36-bone character verification were not run.

## Remote blocker

Fetch failed: the configured SSH key path originally lost its backslashes; retrying with a correct path still returned `Permission denied (publickey)`. GitHub CLI reports its existing token invalid, and HTTPS authentication also failed. The latest origin tip could not be verified. This is a local commit pending authenticated fetch, integration of any newer Dot commits, and push; it is not a successful remote delivery.
