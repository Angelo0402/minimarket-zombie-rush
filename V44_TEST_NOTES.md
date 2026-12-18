# v0.44 — Long-round proof (PRUEBA, not final)

Godot 4.8 project; no APK and no publishing.
- Integrated approved private art proof: original minimarket storefront/interior dressing, with unchanged collision bodies. Before/after uses the same staged Godot camera and same AABB digest.
- Night District: elite appears on real successful releases 20, 40, 60 of 72, not a timer. 9 HP and 36 damage (3× the normal walker's 3 HP / 12 damage), 40 coins, existing brute rig and contact timing, and a static label. Existing cap 16 and district 8 boss unchanged.
- Existing gun and coin sound levels only: pistol -5.0 dB, rifle -5.3 dB, coin -2.5 dB. No new assets or third-party credits.
- The new authored follow-through animation is not integrated. No performance tuning is claimed; the 60 FPS device goal awaits Android profiling.

Tests: night_elite_smoke, campaign_29_smoke, rooftop_boss_smoke,
night_run_clear_smoke, and combat_sweep_night_smoke. The elite test covers
failed spawn, all ordinals, contact at 30/60/120 Hz simulation, solid cover,
one-shot reward protection, pause, full wave clear, and loot loss/restore
around checkpoints. night_elite_capture stages the camera over an actual
release and optionally writes real frames for a small motion preview.

Next design (not implemented): an optional in-run Upgrade Stand during
the between-wave safe period, with "Continue" if skipped; purchases stay
run-local and are banked only by the established checkpoint rules.
