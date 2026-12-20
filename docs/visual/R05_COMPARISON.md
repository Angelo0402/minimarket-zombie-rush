# Visual round 05 — playable minimarket comparison
The opt-in staging script starts the shipped title, selects Play, waits for the opening to finish and repositions the playable survivor inside the existing D1 minimarket. It uses the active shoulder camera, game HUD, world, enemies and collisions. There is no alternate camera or staged image in the normal entry point.

Graphical interactive run from the project root:
`godot --path . --resolution 1560x720 --script res://tools/visual/minimarket_comparison.gd -- --visual-interactive`

Structural CI: `godot --headless --path . --script res://tools/visual/minimarket_comparison.gd`.
The latter fixes the viewport to 1560×720 for normalized projection tests, checks live movement/follow, and exits non-zero for mismatches.

| Anchor | Measured normalized (x, y) |
| --- | --- |
| Hero head joint | (.308, .534) |
| Doorway center | (.550, .444) |
| Repair window center | (.752, .472) |
| HUD reticle | (.500, .501) |
| Nearest cooler landmark | (1.126, .516), off-frame |
| Near shelf landmark | (-.040, .649), clipped |

The doorway and window align horizontally with the visual target; the current head sits lower and farther toward center, and the nearest cooler landmark is out of frame. Those are explicit composition gaps, not evidence that pixels match. No camera tuning, HUD repaint, fixture enemies, collision edits, new scenery or artificial image was introduced. Save the wider general camera/art adjustments for their rounds.

Native check passes: real project, shoulder camera, two grenades, preserved night/fog, gate and byte-identical collision list. A forward stick input moved the survivor and camera around 0.689 m in this run. Capture and visual approval are blocked on this host without a graphical session. Galaxy FPS, Android and physical network play were not measured.
