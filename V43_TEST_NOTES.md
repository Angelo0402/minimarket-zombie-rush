# v0.43 — Systems proof (not final)

Open project.godot in Godot 4.8. This source proof extends the sealed v0.42
Riverfront game. No APK or device FPS measurement is included.
- Pursuers route around physical cover; thin walls block even a long step.
  Existing night horde rules, enemy speeds and damage are preserved.
- Existing zombie poses use an explicit wind-up/contact/recovery timeline.
  Each swing consumes at most one contact, with cover/range rechecked then.
- Pistols/rifles no longer spawn rounds on the far side of cover.
  Contact, Night streak, rewards, and pause behavior are tested.
- Gamepad: both sticks, RT, A, RB, Back/View; Start and Y remain available.
- R4 mission: pick up the tag at River Transit, then file it at Rivera
  Transit in Downtown. Proximity, cover, reload and one-time filing tested.

Relevant Godot checks in tests/: enemy_cover_navigation_smoke,
zombie_attack_timeline_smoke, combat_sweep_night_smoke, gamepad_smoke,
qa_native_mission, v43_contact_qa, v43_contact_d1_qa, v43_dual_input_qa,
campaign_29_smoke, rooftop_boss_smoke and native_multitouch_smoke.
v43_systems_capture stages the real runtime for readable screenshots;
it is not a frame-rate benchmark. The performance goal stays 60 FPS on
the Galaxy S26 Ultra (120 optional), not inferred from desktop.
