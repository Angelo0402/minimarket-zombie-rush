# Night District open world — LOD setup

The open world is a 6×6 city of 28 m blocks separated by 12 m streets (~240 m across). It is entered from the title screen **OPEN WORLD** button and loads `res://levels/open_world.tscn`. Campaign districts 1–9 are unchanged.

Meshes for buildings, the minimarket, cars, lamps, trash and fences were authored with the vendored Bob modeller (`tools/bob/`) and exported as GLB.

## Levels

| Level | What you see | Camera distance | Fade |
|---|---|---|---|
| LOD0 | Bob detailed GLB (window frames, doors, signs, AC, fire escapes, rooftop props, storefronts) | 0–24 m | 5 m |
| LOD1 | Bob mid GLB (window frames, door frames, signs, roof AC) | 20–52 m | 6 m |
| LOD2 | Bob massing GLB (walls + roof / car body) | 46–100 m | 8 m |
| LOD3 | Cheap massing box plus a Y-billboard impostor card | 90–180 m | 12 m |
| HLOD | One box per city chunk | 100–420 m | 20 m |

Godot `visibility_range_*` with `VISIBILITY_RANGE_FADE_SELF` switches the levels. Imported GLBs also keep the engine mesh LODs (`lod_bias = 0.85`).

## Streaming and culling

- Each city block is a chunk with a **Detail** root and an **HLOD** root.
- `open_world_stream.gd` hides Detail past 118 m from the camera and keeps HLOD between 90 m and 430 m.
- Buildings register `BoxOccluder3D` volumes; the viewport enables occlusion culling.
- Collision stays on `map_boxes` AABBs so player movement, shots and zombie steering keep using the existing Night District path.
- Horde spawns use street intersections 10–48 m from the player (`NightCombat.spawn_position`).

## Zombie swarms

Open-world streets also run `open_world_swarm.gd`. Campaign Night District keeps its original 16-actor wave cap.

| Zombie LOD | Range | Behaviour |
|---|---|---|
| Close | 0–22 m | Full rig, animation, separation, attack AI |
| Mid | 22–55 m | Same rig, AI and animation every 3rd tick |
| Far | 55–140 m | Rig hidden; MultiMesh capsule impostors for the pack |
| Beyond | >140 m | Rig despawned / pack frozen until the player returns |

Packs wander street points, hunt the player inside 28–30 m, and converge on gunfire noise for 4.5 s. **Settings → Open world horde density** stores `horde_density` (`0.6` Sparse, `1.0` Normal, `1.6` Swarm). Default Normal caps about 16 close rigs, 24 mid rigs and 90 impostors.

## Runtime budget notes

The project targets the Mobile renderer and Android. Far chunks drop to HLOD, lamps/cars/buildings swap meshes by distance, and only nearby chunks keep LOD0. This is a content/setup target, not a handset FPS certification.

Headless simulation sample on this cloud VM, Normal density, after warm-up: about 16 close rigs, 25 mid rigs, 30 impostors and 14 wave actors; script step average ~1.2 ms, p95 ~1.8 ms. A windowed llvmpipe capture on the same VM ran near 25 FPS / 41 ms and is not a device measurement.
