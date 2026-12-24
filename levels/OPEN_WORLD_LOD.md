# Night District open world — LOD setup

The open world is a 6×6 city of 28 m blocks separated by 12 m streets (~240 m across). It is entered from the title screen **OPEN WORLD** button and loads `res://levels/open_world.tscn`. Campaign districts 1–9 are unchanged.

Meshes for buildings, the minimarket, cars, lamps, trash and fences were authored with the vendored Bob modeller (`tools/bob/`) and exported as GLB.

## Levels

| Level | What you see | Camera distance | Fade |
|---|---|---|---|
| LOD0 | Bob detailed GLB (windows, doors, roof clutter, wheels) | 0–24 m | 5 m |
| LOD1 | Bob simplified GLB (window bands, fewer parts) | 20–52 m | 6 m |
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

## Runtime budget notes

The project targets the Mobile renderer and Android. Far chunks drop to HLOD, lamps/cars/buildings swap meshes by distance, and only nearby chunks keep LOD0. This is a content/setup target, not a handset FPS certification.
