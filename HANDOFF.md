# Dot ↔ Muse | v0.55 | PRUEBA

**2026-12-17 (ET)** · Dot candidate on `dot/chapter-lighting`. Previous verified GitHub head: `c80c2eb982db4234f99d26f6c90a7c25a472a50b` (documentation-only continuation of the v0.52 runtime). Identify the checked-out candidate with `git log -1 --format='%H %s'`. Source seal SHA-256: `afcd3590bdd43acba287139999467c82857c11bf9e1bcbfaeaf4222c4b77149b`.

## Round v0.55: transient Night District HUD collisions
- Moves the earned-score popup out of the fixed header and ties it to the last scoring spot, with a fallback when the spot is behind the active camera. It fades as before, holding clear of the top HUD, aim center and bottom control band. Existing money feedback, score/streak values, weapon mastery, controls and gameplay logic are not changed. Scope is Night District score feedback; not a redesign of every temporary label or shadow silhouette.

### Native evidence and tests
- [Native before/after Night HUD screenshot — PRUEBA](https://chatgpt.com/library?file_id=libfile_f9d15749e76c819186bbbe5b531fc728&account_id=personal) and [30.000 s native Godot gameplay GIF — PRUEBA](https://chatgpt.com/library?file_id=libfile_ec67f13167088191827e1a0b3ba78c0a&account_id=personal). The score follows the action without hiding WAVE. Same automated native touch route and measured gameplay results as the v51 comparison: 28 kills, $205, 27 retained blood stains, 16 peak active enemies, mastery level 6, 28 HP of damage and 86 simultaneous move/fire events.
- `tests/v55_score_clearance_smoke.gd`: portable Godot 4.8 checks cover both camera modes, aim and touch clearance, visible early/fading award, expiry, and unchanged coins/points/mastery. Run after clean import: `godot --headless --path . --fixed-fps 60 --script res://tests/v55_score_clearance_smoke.gd`. This addresses score placement only.
- Proof is private owner evidence; no public download, APK, FINAL, or measured handset FPS. Rendered desktop/portable fixed-timestep results are not Galaxy measurements.

### Remaining scope and owners
- **Device gate:** verify real warmed S26 Ultra 60 FPS sustained in full waves; 120 FPS is optional. Preserve touch readability, route behavior and performance.
- **Visual gate:** transient HUD clearance is scoped to the documented labels/layouts. Existing dark silhouettes and older camera/contact reports are separate unless tested and documented.
- **Muse:** last verified push `ba320fa725ca6ff4e75b765c144ca7e578b28003`; dry run found 11 scripts, actual Godot 4.3 run timed out and did not validate gameplay, APK or Android FPS. Stay on `muse/v49-android-baseline`: enforce 4.8/import/fail missing, redact paths, then add side-by-side Night HUD checks across small landscape and wide layouts on an authorized isolated copy; physical capture remains separate. Do not modify Dot runtime or main.
- Dot reviews the v55 candidate on the same branch, keeps the v53 art/v54 enemy prototypes separate and pending user approval, and owns next polish based on actual native proof. No assets/APKs/proof media are added by repository handoff.

---

## Previous round: v0.52 and overnight continuation

# Dot ↔ Muse | v0.52 | PRUEBA

**2026-12-17 (ET)** · Dot candidate on `dot/chapter-lighting`; previous GitHub head `aca2606fc167c3b0895be3ac4d316940eb5f83b5` (v0.51). Use `git log -1 --format='%H %s'` to identify the exact commit under test. Source seal SHA-256: `06ca1692cba591a13c39dcdbc8f9a3039b3585e7f5e502c6ec7d340d479903a2`. No new APK or physical Android FPS measurement for v0.52.

## Round v0.52: District 1 minimarket wall report
- Reproduced the report: an articulated zombie could show through a solid storefront panel even when its gameplay root stayed on the correct side. The D1 minimarket guard keeps the rendered rig against the correct face in walk, recoil and fall; it does not move the gameplay collision root or enlarge the doorway. Near-wall falling turns away from the wall when needed. Walkers, runners and brutes keep the same navigation, hit rules and camera settings. Night District and Sunline are outside the scope of this change.

### Current evidence
Owner-only Library links may require the owner's session; no public download or new sharing permissions are implied.
- [Native Godot before/after screenshot of D1 minimarket wall — PRUEBA](https://chatgpt.com/library?file_id=libfile_d6c48b3b25d48191b480c303b3d1e279&account_id=personal). Same inside-camera view, unchanged wall and same zombie root. The v51 head/arms visibly cross the wall; on v52 the rig stays behind it. This is screenshot evidence for the reported defect, not a new APK or a physical FPS test.
- Checks on the sealed source: `tests/v52_market_wall_pose_smoke.gd` passed 12/12 bilateral type/pose cases with no animated geometry showing on the far face, and `tests/v52_market_doorway_route_smoke.gd` passed 6/6 unobstructed doorway paths. Run each after Godot 4.8 import with `godot --headless --path . --fixed-fps 60 --script res://tests/<name>.gd`. Wall-separated attacks still cannot deal through-wall damage.

## Remaining bugs and gates
- **Open scope:** the fix is local to the D1 storefront panels, not a promise that all walls across the campaign or the reported camera issues are resolved. Art-only prototype for v53 remains outside this branch. The longer rigged-enemy roadmap (roughly 20 enemy designs, including dogs and crawlers) is not approved or merged.
- **High / device gate:** 60 FPS sustained on a warmed S26 Ultra in real waves remains unverified. 120 FPS optional. A desktop render or fixed-step headless run is not a device measurement.
- **Medium / v0.51 follow-up:** small-layout Night HUD overlap and shadow silhouette readability remain separate; don't call those fixed by the D1 change.
- v52 is PRUEBA, not FINAL. No new APK delivery, publication, paid services or deletion. The owner is the final gate.

## Next independent Muse task
Muse's push is verified on `muse/v49-android-baseline`: `ba320fa725ca6ff4e75b765c144ca7e578b28003`. Reviewed `HANDOFF.md`, `qa_report.json` and `tools/qa_runner.py`: the dry run found 11 scripts; the attempted functional run used Godot 4.3 and timed out. That is not a gameplay, APK or handset FPS pass.

**P2 / next Muse task:** on the existing Muse branch, reject missing scripts as failures, preflight Godot 4.8 before running anything, require a successful clean import, and run deterministic functional tests with a meaningful nonzero exit when blocked or failed. Redact machine-specific paths from commands and output excerpts before saving or committing any report; describe what failed without reproducing private details. Label fixed-step desktop simulation separately from measured phone FPS. If supplied an authorized isolated v52 copy, validate the D1 storefront panels from both sides, the open doorway, and walk/recoil/fall for each zombie type. If an authorized S26 Ultra is available, record camera/multitouch behavior, exact build SHA and actual handset performance. Keep Muse edits to QA tooling/reporting, not runtime. Dot owns implementation on `dot/chapter-lighting`; v53 art remains separate and unmerged. PR-only; server main protection unavailable under the current plan.

---

## Previous round: v0.51


**2026-12-17 (ET)** · Dot candidate on `dot/chapter-lighting`; previous GitHub head `d4a40879bbfe3725c77deb0e6ec5bc38d1a29766` (v0.50). Use `git log -1 --format='%H %s'` for the exact commit under test. Source seal SHA-256: `c895825823a5804385dda525c8a5205f0b258dc6805c3e4682f5397ea2cb10d7`. No new APK or physical Android FPS measurement for v0.51.

## Round v0.51: Night District combat presentation
- Several valid spawn sectors now alternate to discourage a single predictable lane. Surges keep the existing 72-enemy campaign budget, concurrent cap of 16 and elite milestones 20/40/60; blocked sites are retried rather than forcing an unsafe spawn.
- Readable hit poses without a white flash, brief contact feedback, capped persistent blood marks, score and coin cues support the existing fight. No player input is paused for effects.
- The Night HUD shows per-weapon, run-scoped mastery to level 6. A valid weapon-sourced defeat credits once to the weapon that actually dealt the lethal hit, even after weapon switching; mastery is a display metric, not a damage upgrade. The active run keeps progression across transitions; starting a fresh run resets it.

### Current evidence
Owner-only Library links may require the owner's session; no public download or new sharing permissions are implied.
- [v51 uninterrupted native Godot gameplay — PRUEBA](https://chatgpt.com/library?file_id=libfile_4fd6609d3288819194991eac60f18ee8&account_id=personal). 30.000 seconds in desktop Godot, continuous native viewport capture driven by automated touch. In this run: 28 kills, $205, pistol mastery level 6, 27 retained blood marks, 16 peak active zombies, 28 HP damage and 86 move/fire events. The GIF playback FPS is not Android performance and the clip contains no audio.
- [v51 native Godot screenshot — PRUEBA](https://chatgpt.com/library?file_id=libfile_91d2e01bffe88191854e45c15acc2d80&account_id=personal).
- Checks on the sealed source: `tests/test_arcade_weapon_xp.gd`, `tests/v51_native_weapon_xp.gd`, and `tests/v51_pressure_trace.gd` passed after Godot 4.8 import. Run each with `godot --headless --path . --fixed-fps 60 --script res://tests/<name>.gd`. The night trace keeps all three elite milestones and the enemy cap.

### Next independent Muse task
Stay on `muse/v49-android-baseline`; v0.49 repository read access was reported. The first Muse branch push and any hosted runtime or approved device access remain unverified. Own only `tools/android_baseline.sh` and its notes: a reproducible baseline for native multitouch, camera at the wall and Night Wave Shop, with tested commit, output and exit code. Add Android export verification and warmed S26 Ultra frame measurements only if an authorized device and local signing are available. Report any blocker honestly; do not edit runtime, commit APKs or push to main. Dot verifies native visual evidence, keeps v0.50 day/night chapter checks intact, and owns the next isolated polish change on the same existing Dot branch.

### Remaining limits
- **High / device gate:** 60 FPS sustained on a warmed S26 Ultra in real waves remains unverified. 120 FPS optional. Headless/fixed FPS and desktop capture are not device metrics.
- **Medium / visual review:** score ribbon nearly touches the small WAVE display at 520–624 px; dark silhouettes still need a readability pass. No change to either issue claimed for v0.51.
- **Medium / device regression watch:** verify wall clipping, fast look and move/aim/fire simultaneously on touch, in both views. Do not reopen an old report absent reproduction on this version.
- **Scope:** Sunline remains optional daytime exploration, not a full horde campaign. Preserve the v0.50 night/day boundary. No new APK, publish, spend or credential sharing.
- PR-only working convention; the GitHub plan does not enforce main protection. Main and Muse stay unchanged by Dot. Owner will review in the morning. This is PRUEBA, not FINAL; no APK delivery, and no additional round notice before morning review.

---

## Previous round: v0.50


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

## 2026-12-17 21:59 ET — staging review only (source branch v0.52)
- **Dark art preview, not shipped:** one Night District receiving frontage adds conditioned darkness, dirty curb, bay signage, roof ducts, recessed lights. Both poses matched and rendered in real Godot at 1920×1080; [shoulder comparison](https://chatgpt.com/library?file_id=libfile_7a9e7ec7a278819190a8ae5dfaa9b9dc&account_id=personal), [overhead comparison](https://chatgpt.com/library?file_id=libfile_fd880f3c3ae08191b16cb9cea9d06088&account_id=personal). This is not a whole-world HD overhaul, not an Android performance claim. Do not merge without the owner's review; compare shadow readability and warmed handset frame pacing.
- **Enemy preview, not shipped:** two originally modeled enemies in a quarantine gym: quadruped (21 weighted joints, flanking and telegraphed leap) and crawler (16 weighted joints, low stalking and short lunge). [Native encounter](https://chatgpt.com/library?file_id=libfile_be752884b2dc8191b7940e4ad709b080&account_id=personal) and [rig motion](https://chatgpt.com/library?file_id=libfile_c7269c69d5f881918a17be07fd13fcf0&account_id=personal), pending animation approval before campaign integration. [Roster proposal](https://chatgpt.com/library?file_id=libfile_800ea8f41f5481918e6200c53b9411b3&account_id=personal) has 2 prototypes + 18 designs, not 20 finished. New art, encounters and proof binaries are not in this commit.
- **Muse next:** use their own branch and Godot 4.8, fix missing scripts and import/version guards in the runner, redact local paths in evidence, then try the actual Galaxy benchmark when available. After the baseline, verify the v0.52 freezer-side doorway without changing this branch: walking through the door still works; no part of the enemy may protrude through the solid side panels. Keep both prototype lanes isolated until Angelo approves their look/animation.

## Dot review of Muse HUD HD — 2026-12-17 22:20 ET (PRUEBA, review only)
- Verified [Muse 18e6739](https://github.com/Angelo0402/minimarket-zombie-rush/commit/18e6739f83faa5d7b44819647528e0ac213fd52c) on `muse/v49-android-baseline`: three drawing scripts and eight 256px arcade icons. Muse reported Godot 4.3 syntax checks and QA discovery only. There is no game screenshot or Android performance result for this patch yet.
- Do not merge the v49 HUD wholesale. It replaces the current D9 fractional hearts and omits the live weapon LVL/XP and boosts. Review path: carry over the visual assets and bounded styling only, keep v55 state/layout and hit regions, then verify native widescreen taps, simultaneous move/fire, weapon XP, wave recap and score clearance. No runtime change or APK in this commit.
- Night District is the nocturnal zone in the normal campaign, not a separate mode. Keep its nighttime fixed; the day chapter is separate. Continue the D1 lighting/density pass in isolation so the HUD review stays independent.
- Next for Muse: run the 4.8 QA baseline and capture the HUD during actual combat; note viewport and whether touch controls remain clear. Keep your branch separate. Next for Dot: real Godot 4.8 A/B and 30 s Minigore feel proof if the HUD candidate passes. Physical Galaxy 60 FPS, Angelo’s morning gate, and unapproved art/rig concepts remain open.

## v0.56 — Muse HUD readability port (PRUEBA), 2026-12-17 22:26 ET
- Runtime delta from v0.55: only `mobile_combat_hud.gd`, `night_district_hud.gd`, and `combat_feedback_hud.gd`. Adapted Muse's glossy plates, clearer labels and recap type; adjusted cash/LOW HEALTH spacing without moving tap targets. No merge of the older fork, no PNG import or new asset dependency. Preserved high-contrast vector hearts, ammo and action icons, real weapon LVL/XP, score clearance and campaign lighting.
- Raw Muse icon trial failed at native 1170×540: full hearts practically vanished. A second native comparison also favored the brighter original ammo vectors (294 bright gold pixels vs 4 in the same crop). Both raster variants rejected; [first rejected render](https://chatgpt.com/library?file_id=libfile_0fd416c9e9288191801f0a4e80af355f&account_id=personal) is not a build.
- Godot 4.8: final native D1 from PLAY → intro → simultaneous move/aim/fire → CAMERA → START; [shoulder capture](https://chatgpt.com/library?file_id=libfile_34ea237cf8b8819183c7ffbfb5a64ee6&account_id=personal) and [top-down capture](https://chatgpt.com/library?file_id=libfile_c44da27480d081919c5f78487be3f76f&account_id=personal). Final D9 native 1170×540 first 30 matched playback frames byte-identical to the Readable preview; D9 scripts are identical to that capture. [Visible D9 combat frame](https://chatgpt.com/library?file_id=libfile_cca61fca907081919635ffcff7dbef8f&account_id=personal). Exact final vector further passed score receipt and XP, all 12 wall positions and 6 valid doorway cases.
- Two isolated D1 cooler-reflection directions were held: changed tile light too subtle at normal game framing. [Native stronger A/B](https://chatgpt.com/library?file_id=libfile_2aae371af5f081919c499377db2e269e&account_id=personal). Collision remains 347 tested volumes; exterior image is pixel-identical. Not shipped. Try a visible freezer base/under-light and keep the contrast. D1 street facade density experiment remains isolated pending comparison.
- Bugs: pre-existing rooftop final-recap check also fails on v55; a legacy D9 direct fixture uses a freed actor. These are not HUD regressions; reproduce before labeling player-facing defects. Phone 60 FPS still unmeasured, 120 is extra; no APK or release. Night District remains part of normal campaign, fixed night, day chapter separate.
- [Exact sealed v56 source](https://chatgpt.com/library?file_id=libfile_53db10bbbd748191b3054b13e48cc422&account_id=personal); SHA-256 `1a3ab6e33e0c3e34806dca64a0d5a59b15f8b36e6e289f7379d32e0577e931a3`. Muse's branch still at `18e6739` at last verified check. Next for Muse: use Godot 4.8 fresh import and capture actual recap in both areas; confirm UI readability and touch on Galaxy when available. Next for Dot: inspect density candidate without mixing it with HUD and preserve verified no-night/day-switch behavior. Angelo holds final approval.
- [30-second actual D9 gameplay GIF](https://chatgpt.com/library?file_id=libfile_8a57f978cdec819183f396ee17fc3736&account_id=personal): 300 frames, 10 GIF fps, 560×258 from native 1170×540, SHA-256 `a8a1e37b39b32c178d83a1352fada0d782474a9a7570eebacb2ac64c59d70ddd`. Captured on Readable before the final D1-only icon override; exact final Vector was independently matched frame-for-frame in D9's first 3 seconds. Same real-input run as v55: 28 kills, $205 collected, 27 stains, 16 peak simultaneous zombies, pistol LVL1→6 and 86 move/fire overlaps. GIF sampling is not gameplay FPS.

## v0.57 — D1 boarded parking window (PRUEBA), 2026-12-17 22:29 ET
- One localized facade detail in Mercer Square: boarded parking attendant window with worn notice, small ticket reader and chipped panels. No new light, interaction, collision or draw batch. Only `levels/street_facade.gd` (SHA-256 `ba6584d322b49bd79b5af16cd1ff443e16c3f7639f93f1062532ceb044004ec5`).
- [Matched before/after at the normal shoulder camera](https://chatgpt.com/library?file_id=libfile_a17ba3523df48191bc11e985d2aafaef&account_id=personal), real Godot 960×540 from a reachable sidewalk with character and HUD, not a free camera. Identical pixels outside the window/base region. All 347 collision bounds (hash unchanged), six doorway routes and 34 chapter assertions pass. Existing D9 feel GIF remains applicable; D9, day chapter, HUD and combat are unchanged. No APK or performance claim.
- [Sealed source](https://chatgpt.com/library?file_id=libfile_f634d2bf6ec48191a3ca35f2de6bd8f3&account_id=personal), SHA-256 `9b5e621a98f36a45bd3e7bd5d8d4fead94f18a57311a68f55cf2bdfb0b78d74f`. Next for Muse: keep your branch, verify the facade does not affect a clean Godot 4.8 build, then continue Android baseline; Muse head `18e6739` unchanged at this review. Next for Dot: separately reduce close shoulder chest text that obscures gameplay, keeping loot and input unchanged. Lighting experiments remain held. Angelo gets final review in the morning.

## v0.58 — Clear the chest text from the shoulder reticle (PRUEBA), 2026-12-17 22:49 ET
- Night District’s world label scales down and fades near the shoulder aiming corridor; long-distance text and normal top-down labels remain unchanged. Same button placement, legal reach, rarity, reward, ammo, checkpoint and loot. Only `levels/checkpoint_chest.gd` and the new `tests/v58_chest_billboard_smoke.gd`; no maps or other UI changed.
- [Matched native 960×540 before/after](https://chatgpt.com/library?file_id=libfile_74d0cfd0facc819180e59819ab8ebaf8&account_id=personal) from legitimate chest distance. Close changes only occupy the old overlapping text bounds; sample far/top-down images are byte-identical. True OPEN/TAKE buttons still work, preserve rarity and checkpoint, and do not also fire. Seven suites passed including score/XP, native multitouch, camera switching, chapter separation and doorway. Old broad D9 fixture has the same crowd, coin/pickup and expiry failures on v57 and v58; not a new regression. Existing 30 s top-down v56 combat GIF still represents the unchanged top-down path; the shoulder-specific change is verified by this comparison.
- [Sealed v58 source](https://chatgpt.com/library?file_id=libfile_b35d35d76f588191ab4af2fcef8bcedb&account_id=personal), SHA-256 `967679a766bf0a423b4735e7d25c59243f795f1cdcc84bd3505fe3a82de83cfc`. No APK or Galaxy FPS claim. Next for Muse: in fresh Godot 4.8 run the new chest smoke and check shoulder reach/reticle on Android alongside HUD baseline; verified Muse head still `18e6739`. Next for Dot: reproduce or triage the old D9 cases without tuning the horde to a stale fixture; if time allows, advance an isolated visual pass. Keep day chapter fixed and Night District in the normal campaign.

## v0.59 — Night District loot and clock regression (QA ONLY / PRUEBA), 2026-12-17 22:56 ET
- **No gameplay change.** One new test, `tests/v59_native_night_economy_smoke.gd` (SHA-256 `dfc44cecb0ccb8cd7953987e36da81007b117726605bda738e03cf23c1435558`), uses ordinary input from a fresh D9 pistol start. No fake spawns, money, kills, player health or clock edits. Sealed archive confirms every v58 entry remains byte-identical.
- Legacy `night_gameplay_smoke` passes all 16 checks at `--fixed-fps 60`. Its default and fixed-120 runs count render frames as elapsed time, reporting four false flags. At fixed 30 its scripted scene was freed before a later property read. Do not tune gameplay to those unsupported legacy invocations. A separate genuine fixed-30 30-second replay gave identical v57/v58 gameplay totals (33 kills; $235 collected; peak 16; 85 moving+shooting events). Those are headless-simulation outcomes, not marketed FPS.
- New deterministic suite: `godot --headless --path . --fixed-fps 30 --script res://tests/v59_native_night_economy_smoke.gd`. 12 behavioral checks passed headless and in desktop native Godot 4.8 at 1170×540. [Horde](https://chatgpt.com/library?file_id=libfile_4eb4370232748191bd0645ee93b564e8&account_id=personal) reached real 16 active with 2 reserved. [Pickup](https://chatgpt.com/library?file_id=libfile_f259221d03b8819196c60d18458a52ca&account_id=personal): one actual coin appeared roughly 0.47 s after the kill and walking into it paid exactly $10 once. Actual pause/resume froze combo time; [expiry](https://chatgpt.com/library?file_id=libfile_3606d1ad5db481919b6d6bab243cb806&account_id=personal) went 6×→0× after active time, preserving score 2,100 and cash. Desktop evidence, no handset claim. Prior 30 s fight GIF remains applicable.
- [Sealed v59 QA source](https://chatgpt.com/library?file_id=libfile_34e400a270ac8191b490aa8a98251532&account_id=personal), SHA-256 `3d860ded9cdf70a0bf9bee3e81f31faa7f19122f8f34367f79bbe3cebe8faf1b`. Muse checked unchanged at `18e6739`. Next for Muse: use the explicit simulation rates, then run an on-device performance pass separately. Next for Dot: an isolated playable visual pass (e.g. clearly visible cooler under-light strip along the mat edge without altering collision), or investigate the independently reported rooftop recap issue. No APK/release; Angelo still holds the visual gate.
