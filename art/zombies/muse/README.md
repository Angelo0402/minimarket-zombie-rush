# Muse original zombies — Minimarket

Two normal zombies, designed and built by Muse for Angelo's Minimarket:
Zombie Rush. Procedural Blender geometry and materials only
(`tools/build_muse_zombies.py`, .blend sources included). CoD AW (Host/Oz)
and PvZ images Angelo shared were studied online as mood references
only (deformity/asymmetry/glowing eyes; big head/arms-forward readable
silhouette): no model, texture, rig, animation, logo or character
design was copied or imported. Dot approved the v3 direction
2026-12-22; same bone names, six clips and size for integration.

## Authorship / license

Original work created 2026-12-22 for this project. No third-party assets,
so no external license or attribution is required. Free for use in the
game, including commercial distribution.

## Files

- `cajero_nocturno.glb` — v3 reference redesign (Angelo rejected v2):
  gaunt hunched cashier, oversized bald head, infection boils on the
  jaw/neck, one glowing amber eye + one milky dead eye, slack jaw with
  chunky teeth, exposed ribbed chest, torn teal polo, crooked dark
  apron, claw hands, one bare foot.
- `repartidora_freezer.glb` — v3: stocky freezer delivery zombie,
  oversized head, bulging uneven glowing eyes, wide toothy mouth,
  crooked cap over a bun, open torn vest with stitched exposed belly,
  thermal backpack with ice packs, one bare foot.

## Contract for Dot (integration)

- 23 bones: root/pelvis/spine/chest/neck/head/jaw, clavicle/upper_arm/
  forearm/hand L+R, thigh/shin/foot/toe L+R.
- Clips (24 fps authored): `Idle` 48f/2.00 s loop, `Walk` 25f/1.04 s
  loop, `Run` 17f/0.71 s loop, `Attack` 24f/1.00 s (windup f9,
  strike f14 hands forward, impact hold f14-f17, recover f24),
  `Hit` 14f/0.58 s (flinch f4, hold to f7), `Death` 36f/1.50 s
  (falls back, impact f18, hold, settle f27-f36). Walk/Run are full
  cycles: first and last keys match, no loop pop. Every bone is keyed
  at clip start/end (no constant-channel poses).
- In-place locomotion: no root translation in Walk/Run; the actor moves
  the node. Actor speeds in game: walker 1.24 m/s, runner 2.52 m/s.
  Attack root lunges forward at the strike; damage frame f14 (0.58 s).
- Feet at origin, height ~1.62 m (cajero, hunched) / ~1.50 m
  (repartidora) before actor scaling; normal zombies stay smaller than
  the player and fit door frames. Suggested hitbox capsule: radius
  0.34 m, height 1.55 m (cajero) / 1.42 m (repartidora), centred x/z.
- Vertex-coloured body + emissive eyes: **2 meshes / 2 materials /
  2 draw calls per zombie** (v1 was 29-30 meshes), no textures,
  ~3.8-4.2k polygons each, rigid per-bone weights, sunken eye sockets,
  hair, torn/reflective clothing details for night readability.
- Dot owns enemy integration (windows/ground entry, crawler, dog,
  combat tests). Muse does not edit `main.gd`, `levels/open_world_*`
  or the dog; Dot does not edit this folder, lobby or co-op.

## Proof

- `tests/muse_zombies_smoke.gd` — loads both GLBs, checks 23 bones,
  6 clips, sane height.
- `tests/muse_zombies_capture.gd` — real gameplay street capture:
  both walk at the player, then Attack (GIF for Angelo).
