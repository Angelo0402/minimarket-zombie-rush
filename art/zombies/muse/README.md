# Muse original zombies — Minimarket

Two normal zombies, designed and built by Muse for Angelo's Minimarket:
Zombie Rush. Procedural Blender geometry and materials only
(`tools/build_muse_zombies.py`, .blend sources included). CoD and PvZ
images Angelo shared were mood references only: no model, texture, rig,
animation, logo or character design was copied or imported.

## Authorship / license

Original work created 2026-12-22 for this project. No third-party assets,
so no external license or attribution is required. Free for use in the
game, including commercial distribution.

## Files

- `cajero_nocturno.glb` — tall, hunched night cashier: backwards cap,
  minimarket apron, blank name tag, receipts in pocket, one dragging arm,
  asymmetric eyes/brows, missing front teeth.
- `repartidora_freezer.glb` — short, wide freezer delivery zombie:
  puffy orange vest, scarf, square thermal backpack with ice packs
  spilling from a tear, heavy cheeks, lower fang.

## Contract for Dot (integration)

- 23 bones: root/pelvis/spine/chest/neck/head/jaw, clavicle/upper_arm/
  forearm/hand L+R, thigh/shin/foot/toe L+R.
- Clips (24 fps authored): `Idle` 48f loop, `Walk` 25f loop,
  `Run` 17f loop, `Attack` 24f (windup ~f9, strike f14, recover f24),
  `Hit` 14f, `Death` 36f (falls back, end pose holds).
- In-place locomotion: no root translation in Walk/Run; the actor moves
  the node. Attack has a small forward root push at the strike.
- Feet at origin, height ≈1.66 m (cajero, hunched) / ≈1.50 m
  (repartidora) before actor scaling; normal zombies stay smaller than
  the player and fit door frames.
- Flat-color Principled materials, no textures; emissive eyes for night
  readability. ~4.1k polygons each, rigid per-bone weights.
- Dot owns enemy integration (windows/ground entry, crawler, dog,
  combat tests). Muse does not edit `main.gd`, `levels/open_world_*`
  or the dog; Dot does not edit this folder, lobby or co-op.

## Proof

- `tests/muse_zombies_smoke.gd` — loads both GLBs, checks 23 bones,
  6 clips, sane height.
- `tests/muse_zombies_capture.gd` — real gameplay street capture:
  both walk at the player, then Attack (GIF for Angelo).
