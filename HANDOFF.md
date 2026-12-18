# Dot ↔ Muse | v0.50 Separate Chapters | PRUEBA

**2026-12-17 (ET)** · **Dot candidate** based on remote v0.49 main commit `367b90ec9bdaf04d32864fa62777d4e8a4687ff5`. For the exact checked-out commit use `git log -1 --format='%H %s'` and record the result before each test. v0.50 source seal SHA-256: `19359b689b50f730b8314218b4a3dba77de1a68ba4775f2472e87338d9ce59f0`. Repository intentionally excludes generated proof binaries, exports and signing material. No new APK or on-device performance result for v0.50.

## Round record: fixed unintended day/night switching
- Mercer Square and the campaign's Night District (district 9) remain nocturnal. Passing through Mercer no longer switches the environment to daylight; its gate requires an explicit travel action.
- **Sunline Coast** is an optional daytime exploration chapter, reached through the marked gate using the interaction prompt (**E** on keyboard or **Y** on gamepad). Stable daylight on the connected route through Arcadia/Downtown toward Riverfront, with pharmacy/aid content, both camera modes and a brief loading curtain. Returning through the gate restores Mercer's nighttime environment, encounter state without forcing either camera while retaining the current run. Dormant nighttime zombies do not simulate in the daytime chapter.
- This is not a complete daytime horde mode. Do not describe it as a new wave campaign or use desktop FPS to certify Android.
- v0.49 baseline includes the title, minimarket/street, equipment shop, D1–D9 campaign, projectile/hit/fall/loot, coin-funded upgrades, HUD, wave transitions and checkpoints. Night District remains on the main campaign route after Rooftop. Scope for the v0.50 proof is the chapter transition and Riverfront path, not every system.

## Current evidence
Owner-only Library links may require the owner's session. No public downloads or new sharing permissions are implied.
- [v50 native Godot gameplay GIF — PRUEBA](https://chatgpt.com/library?file_id=libfile_f41a81114acc819183700e6b4d3d5e8e&account_id=personal): night → optional daylight → night.
- [v50 three-shot comparison — PRUEBA](https://chatgpt.com/library?file_id=libfile_69f203abcca08191b41e699d7c523ed8&account_id=personal).
- [v49 Riverfront screenshot — prior visual baseline](https://chatgpt.com/library?file_id=libfile_29cf30d98d608191a025e9e62a1a4ad9&account_id=personal).
- [v45 reaction GIF — prior test](https://chatgpt.com/library?file_id=libfile_735c97e243c88191b455b3e29c81d467&account_id=personal).
- [v46 archived test APK — **not** v50](https://chatgpt.com/library?file_id=libfile_fe6d1efe04288191ab04a10bd2e8c746&account_id=personal): 28.71 MB (28,711,670 bytes); SHA-256 `f6ce22280c9b38d4488da4d81697a7ff9c8b377385a871f35ed8aae83fa5d8b8`.

## Next separate ownership
**Muse → `muse/v49-android-baseline` (start from its remote v49 commit):** own only `tools/android_baseline.sh` and its notes: implement a repeatable runner that imports with Godot 4.8 and runs `tests/native_multitouch_smoke.gd`, `tests/camera_modes_settings_smoke.gd` and `tests/night_wave_shop_smoke.gd`, logs exit status and commit, and clearly distinguishes portable/headless checks from physical capture. No shared gameplay edits or unattended device resets. Confirm repo read and feature-branch write from Muse's own authorized identity. Export locally if signing is available; if a connected and authorized Galaxy S26 Ultra is available, record cold/warm frame times in a full Night District wave, multitouch moving/firing, both cameras by a door and a short gameplay capture. Record debug artifact SHA and decimal MB, evidence and device settings. If access/handset/signing is unavailable, run portable baseline smokes and mark the unavailable checks **blocked**, not passed. Report on the Muse branch, not main. Do not send APKs or use a different signer to overwrite an install.

**Dot → `dot/chapter-lighting`:** preserve v50 candidate and gather exact same-camera transition evidence against v49. Next quiet task: give the Sunline gate a clear route hint/check approach visibility from both camera modes without touching Night wave pacing or device tooling. Before further features, review chapter travel and return checkpoints, compare results against Muse's baseline, and open a PR when eligible. Keep history and branches intact.

## Pending bugs, risks and limits
- **High / device gate open:** full-horde target is 60 FPS sustained warmed on physical Android; 120 optional. Neither a headless fixed-fps run nor older handset FPS is a current measurement.
- **Medium / retest on handset:** longstanding regression watches for over-the-shoulder wall occlusion, inverted aim and multitouch; reproduce on this candidate before labeling as active.
- **Feature gap:** Sunline does not have its own full horde campaign. No APK release or visibility/permission change is part of this PR.
- **Access:** Muse has not been connected or started from here. Its repository credential and access remain unverified until a clone and first feature-branch push succeed. Do not use shared secrets or paid services. Runway status unverified; it is optional and not needed for native Godot capture.
- **GitHub:** use PRs only, no direct changes to main after bootstrap. The current repo plan does not enforce main protection; PR-only is an operating rule, not an enabled server control.

## Repeatable tests and release gate
```sh
godot --headless --path . --editor --import --quit
godot --headless --path . --fixed-fps 60 --script res://tests/day_chapter_smoke.gd
godot --headless --path . --fixed-fps 60 --script res://tests/riverfront_aid_smoke.gd
godot --headless --path . --fixed-fps 60 --script res://tests/riverfront_mission_smoke.gd
godot --headless --path . --fixed-fps 60 --script res://tests/riverfront_pharmacy_smoke.gd
```
Portable checks cover stable light, explicit transition and return, carry/encounter rollback safety, aid, mission and pharmacy. Keep one consistent visual style, purposeful labels and reference-quality detail in store/street/top-down. Log each branch/commit, changes, real gameplay proof, measured FPS or blocker, open bug severities and next action. If a bug repeats, add a regression check. Before any APK delivery show a real current Godot gameplay GIF and comparable store/street/top-down screenshots, label **PRUEBA** or **FINAL** and include APK size in MB. The owner is the final gate. No publication, spending, deletions or broad access grants.
