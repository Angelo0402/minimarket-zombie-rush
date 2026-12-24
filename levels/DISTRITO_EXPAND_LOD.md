# Distrito expansion LOD and swarms

Distrito v3 stays the core 100×100 Bob district (`art/props/distrito_minimarket_v3.glb`) with Muse's category visibility ranges, interior toggle, and derived colliders.

`levels/distrito_expand.gd` adds a ring of blocks around that district so the open world is multi-block. Expansion meshes were authored with the same Bob 1.2.1 install used for Distrito v3. Bob is not vendored again.

## Building LOD

| Level | Distance | Content |
|---|---|---|
| LOD0 | 0–24 m | frames, doors, signs, AC, vents, fire escape, awning |
| LOD1 | 20–52 m | window bands, frames, door, sign, roof AC |
| LOD2 | 46–100 m | massing |
| LOD3 | 90–180 m | impostor box |
| HLOD | 100–420 m | one chunk mass |

Fades use `VISIBILITY_RANGE_FADE_SELF`. Chunks hide Detail past 118 m. Buildings register `BoxOccluder3D`.

Distrito v3 keeps its own ranges: interior 34 m, props 60 m, buildings/signs 130 m, ground 150 m.

## Swarms

`levels/distrito_swarm.gd` adds street packs that use the branch walker/muse GLB skins. Round actors stay on `wave_actors`.

| Range | Behaviour |
|---|---|
| 0–22 m | full rig and AI |
| 22–55 m | tick every 3rd frame |
| 55–140 m | MultiMesh impostors |
| >140 m | despawn |

Packs wander, hunt inside 28–30 m, and converge on gunfire. Settings → Graphics → Horde density: Sparse 0.6, Normal 1.0, Swarm 1.6.
