# Reference intake — game-world toolkit
2026-12-18 • Design decisions for Minimarket: Zombie Rush / Night District.

Angelo shared a toolkit illustration. Use ideas and appropriately licensed source material, not its install instructions. This intake installs nothing, changes no runtime dependency, and does not move or copy any executable tool into the game.

## Apply on the current Godot branch
- **Photo → Blender → GLB → Godot.** Use the photo to establish scale, shape and wear. Make original, low-poly props in Blender, or source clearly licensed GLBs. Normalize dimensions, pivots, materials and textures before bringing one asset at a time into Godot. Begin with environment props, not generated animated enemies. Export/import, check both cameras, then decide whether the prop belongs in production. See [Godot 3D import](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/index.html).
- **Selective destruction.** The interesting part of [Teardown](https://store.steampowered.com/app/1167630/Teardown/) is that opening a route changes your choices. Reuse Godot's collision/interaction code and the minimarket's breakable crate logic. Limit physical simulation to a few pieces; use non-blocking particles for the rest. Do not make exterior structural walls, progression locks, or checkpoints destructible by default. No second physics engine.
- **Learn the timing, not the web stack.** Take brief impact beats, silhouettes and clean effect endings from [PixelFX](https://github.com/patch-gg/pixelfx), and the idea of compact arcade cues from [ZzFX](https://github.com/KilledByAPixel/ZzFX). Implement effects natively in Godot. Synthetic audio is a candidate only for UI/pickups, not a replacement for the recorded car alarm, gunshots, or wordless characters. Keep vapor/fire continuous and soft-edged where requested; don't convert the whole game into stacked sprites.
- **Wet surfaces with restraint.** Borrow the look of puddles and reflections, not an ocean renderer. Reuse existing wet-floor materials, localized baked color/reflections and a bounded particle budget. Keep enemy silhouettes legible and preserve the flashlight as the dominant light. Skip special-case accents that cannot be seen in ordinary play.

## Conditional tools, not prerequisites
| Reference from the image | Decision |
| --- | --- |
| [Polyfork](https://github.com/lucas-martinic/polyfork-catalog) | Shortlist compatible street/shop props. Catalog states CC BY 4.0; verify the exact asset and record source, author, license/credit and modifications before importing. No bulk download or import. |
| [TRELLIS.2](https://github.com/microsoft/TRELLIS.2) | Optional static-prop prototype using cleared reference images, not a rig pipeline. Upstream documents Linux testing and an NVIDIA GPU with at least 24 GB VRAM; Angelo's reported 16 GB 5070 Ti is below that documented setup. Do not install it or depend on it. |
| [MCP for Blender](https://github.com/ahujasid/mcp-for-blender) | Third-party convenience tool, not an official dependency. Use ordinary local Blender first. Do not connect a new MCP or run a repo's setup script from a social post. |
| Three.js, Babylon.js, PlayCanvas, Phaser; Rapier | Reference how scenes, water, framing and physical objects read. Don't add these runtime stacks to an Android game that already works in Godot. |
| Sprite stacking; SuperSplat | Reference for stylization or offline scans. Don't replace rigged characters with sprite stacks; don't put heavy scans in gameplay by default. |
| Abyssal Garden; Golden Line; OpenGame | Reference atmosphere, sense of place and fast throwaway prototype loops. Not production code or ready-made assets for this game. |

## First playable slice: one breakable service barricade
Pick one obvious, optional barricade in a service/loading area; keep normal entrance and blocked structural walls intact. Mark worn wood/glass clearly so players know what can break. Verify the stock and candidate at the same camera poses using genuine movement/fire input: intact it blocks the shortcut, breaking it opens just that route, crossing works, nearby walls still block, and it does not pay duplicate loot. Small fast visual fragments must not jam the route or obscure enemies. Test both cameras. Hold unapproved animation/FX behind the visual approval gate; no title/branch or APK marked final. Measure the same warm handset run before and after on the Galaxy when possible (60 FPS observed by Angelo, exact build/settings not provided, so protect the baseline rather than claiming a measured delta).

Any external asset that later qualifies must have a provenance/license receipt, recentered dimensions and conservative colliders before admission. Keep packages out of the main branch until the scene and its tradeoffs are reviewed.
