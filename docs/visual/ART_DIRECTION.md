# Art direction | Native Mobile
Use the supplied image for hierarchy: an orange silhouette in front of the camera, cyan doorway and cooler depth, a contrasting expressive enemy face. Target a colorful dark room, not a low-exposure room. Preserve the selectable heroes/presets and existing camera, collisions, behavior and controls.

| Surface | Starting point |
|---|---|
| Painted hardware | Slate, low metallic, broad satin highlight. Existing aisle uses .16/.60. |
| Tickets, cardboard | Matte cream/ochre, metallic 0, roughness .80–.95. Existing tickets use .88. |
| Cooler | Muted cyan reflection fragments on existing glass; no emissive glass coverage and no additional lights. |
| Wet tile | Retain grout; dry .55–.75 and wet patches .18–.32 proposed, not changed yet. |
| Hoodie and cargo | Woven charcoal, nonmetallic, roughness .75–.90. Seams and dirt in shared atlas, not individual drawables. |
| Infected skin | Muted olive, nonmetallic, roughness .55–.75. Eyes only for local emission; teeth/jaw/brows must read without emission. |
| Backpack | Dark fabric, orange matte tabs, separate hardware from fabric in the material. |

Author albedo in sRGB and scalar masks as data. Use UV unwrap where textures are needed, dedicated UV/texel-density review; current two zombie GLBs have no UVs. Align UVs and material slots across wardrobe presets while preserving IDs and sockets. Use mipmaps and atlas padding. Prefer one map/atlas shared across variants; use mobile compression only after validating visible quality. Keep fixture lamps emissive only locally; avoid real-time SSR, extra lights per shelf or project-wide renderer changes without evidence. Three existing aisle MultiMeshes use per-instance colors and no shadows; reuse geometry and bounds. No physics on decorative debris. HUD/gameplay colors remain independent: armor is blue, health red, gold rarity local to items, and ambient cyan must not imply interactive pickups.
