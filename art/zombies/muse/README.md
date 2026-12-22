# Normal zombies — zombie10 (PRUEBA, Angelo approved 2026-12-22)

Angelo supplied `zombie__1__10_kmyf.zip`, saw the Blender 360 GIF, said
"sí" and explicitly accepted the license risk. This replaces the rejected
Muse v3 normal zombies in the same two slots/paths so Dot's integration
(`levels/open_world_muse_zombie_skin.gd`, crawler, window/ground entries,
heavy variants) works unchanged. No `main.gd` / `open_world_*` edits.

## License — RISK ACCEPTED, NOT CLEARED

- The ZIP contains no license, author or readme: `source/zombie1.fbx`
  (Cinema 4D) + 4 textures.
- Probable match: Sketchfab "Zombie" by pooiloui2, CC BY 4.0 —
  https://sketchfab.com/3d-models/zombie-74f9ee1ed8c547f99c440cd329dd37e8
- Red flag: FBX authored by "Dries" (2018) predates the 2020 Sketchfab
  upload, so it may be a re-upload; CC BY credit does not prove authorship.
- Angelo accepted this risk 2026-12-22 for PRUEBA. **Do not ship to a
  store / commercial release until origin is clarified.** Keep this note
  and the pooiloui2 CC BY credit with any distribution.

## Conversion (`tools/build_zombie10.py`, Blender)

- 68 bones -> 23-bone contract (root/pelvis/spine/chest/neck/head/jaw,
  clavicle/upper_arm/forearm/hand L+R, thigh/shin/foot/toe L+R); finger,
  eye, lip and ankle weights merged into hand/head/foot, max 4 influences.
- 1 mesh / 1 material / 1 draw, 7,568 tris, textures 2048 -> 512 JPEG,
  specular wet look remapped to roughness 0.92. GLB ~0.50 MB each.
- Two tints in the existing slots: `cajero_nocturno.glb` (pale green) and
  `repartidora_freezer.glb` (darker teal-green). Same model, Angelo's pick.
- Clips (30 fps): `Idle` 2.0 s and `Walk` 1.33 s from the original take
  (idle f20-80, in-place walk cycle f172-212) with zombie arms-forward
  reach added; `Run` 0.8 s derived from Walk + lean; `Attack` 1.0 s
  (windup, strike f17, hold, recover), `Hit` 0.6 s flinch back and
  `Death` 1.5 s fall-back/settle authored on the rig. Feet stay attached
  (ankle-prune re-parent fix verified in Death render).
- Height 1.94 m raw, exported at 0.85 scale = ~1.65 m in game.

## Proof

- `tests/muse_zombies_smoke.gd` — 23 bones, 6 clips, sane height.
- `tests/muse_zombies_capture.gd` — real gameplay capture (GIF for Angelo).
- Galaxy 60 fps still pending on Angelo's phone; VM does not prove FPS.

## 2026-12-22 animaciones aprobadas + rodillas (PRUEBA)

Angelo approved Crawl/Rise/Grab/Barricade/Scream and the gameplay set
(walker/runner/crawler/window/ground/attack/hit/death), then ordered:
loose not stiff, no T-pose, knee articulation. The 6 core clips are the
loose+knee versions (shin flex verified in Blender: Walk max ~99-103 deg
thigh/shin angle, Run ~102-104, Idle 29-45, Attack 33-51, Hit 29-54,
Death 29-79; Crawl 27-49, Rise 15-101). GLBs now carry 14 clips:
Idle/Walk/Run/Attack/Hit/Death/Crawl/Rise/Grab/Barricade/Scream/
Crawler/WindowClimb/GroundRise, 23 bones, 1 draw, ~0.74 MB each.
Gameplay code still drives Idle/Walk/Run/Attack/Hit/Death by name;
the extra clips are in the GLB for Dot's entry/barricade wiring.
Old Quaternius male/female GLBs deleted at Angelo's order; walker/boss
fallbacks repointed to zombie10, no fallback model remains.

## 2026-12-22 forward fix: zombie de espalda (PRUEBA)

Angelo saw the zombie back-first. Measured: GLB faced -Z (toes -0.106 z,
Attack hands -0.52 z from chest) while actor heading is +Z
(`main.gd` `atan2(step.x,step.z)`; window route `rotation.y=PI` moving -Z;
death fall `rotation.x=-PI*0.49` = back/face-up only for +Z; crawler mount
pitch +1.36 = prone face-down only for +Z). Old Quaternius slots faced +Z.
Cause: `tools/build_zombie10.py` Blender pi flip ("face +Y"); +Y Blender
exports to -Z glTF. Fix: yaw pi on GLB scene root only
(`tools/fix_zombie10_forward.py`, idempotent), clips/bones/mesh untouched,
loose+knee numbers identical. After: toes +0.106 z, Attack pelvis
+0.04 -> +0.34 z toward player, Death ends head z=-0.76/y=0.30 lying on
back, Crawl/Crawler head +Z feet -Z prone. No `main.gd`/`open_world_*`
edits. Note: both GLBs are byte-identical at e77f162 (tints lost in the
14-clip build) -- pre-existing, not changed here.

## 2026-12-22 legs fix: "Y las piernas" (PRUEBA)

Angelo saw the backfix GIF and asked about the legs. Measured FK over
skinned foot vertices: Idle foot minY -0.070 (skin calibrates ground
from Idle), Walk -0.116, Run -0.079, Attack -0.083 -- Walk buried up to
85% of the foot ~70% of the cycle, pelvis retargeted too low for the
0.823 m leg. Fix `tools/fix_zombie10_legs.py` (idempotent): pelvis Y
Walk +0.055, Run +0.035, Attack +0.020; Idle/Hit/Death untouched.
Knee rotations unchanged (Walk flex 4-93 deg). Gait skate: code stride
1.35/1.68 vs authored cycle Walk ~1.14 m / Run ~1.41 m (x0.91 = 1.28,
heavy 1.58); `open_world_walker_motion.gd` now uses measured strides
for muse zombies and never resets phase on clip change; phase seeded
per actor in `open_world_muse_zombie_skin.gd`. Gate:
`tests/zombie10_legs_smoke.gd` + lateral legs capture
`tests/zombie10_legs_capture.gd`.
