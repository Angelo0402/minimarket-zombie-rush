# v0.42 Riverfront — proof build source

A walkable continuation of District 1, not a standalone mode. From Downtown,
follow the center road north to Riverfront, or detour down the west-side
brick Riverwalk using the R4 pavilion and Downtown signs. The pharmacy is east
of the road. Enter through the actual doorway: top-down hides the pharmacy roof
only inside, and the optional first-aid shelf can be used once per run when
health is missing. The existing Pause → Wardrobe menu supports named, local
outfit presets separately from the current outfit.

Open project.godot in Godot 4.8 and play the main project. Authored checks:
- tests/riverfront_route_smoke.gd: title, native touch all the way north and back, camera switch, path and cap.
- tests/riverfront_pharmacy_smoke.gd: real doorway and rack collision, roof in both cameras.
- tests/riverfront_aid_smoke.gd: touch, keyboard, pad, full/occluded/cancel, once-only.
- tests/preset_qa.gd: run with a 1280 or 1560 path argument, then again with a second argument (e.g., relaunch) using the same fresh XDG_DATA_HOME to prove persistence.
- tests/riverfront_capture.gd: optional staged engine screenshots, not a native traversal test.

Desktop/headless proof only. Android device FPS, APK, city-wide 10× growth,
and any new animations were not part of this result.
