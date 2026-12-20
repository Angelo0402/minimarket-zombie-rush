# Dot ↔ Muse | v0.49 | PRUEBA
**Sealed source:** v0.49 Riverfront Frontage. **Handoff:** 2026-12-17 (ET). **Git identity:** `git log -1 --format='%H %s'` prints the exact checked-out commit; use it on every test report. Seal input SHA-256: `073276efac399c4052c83cf52db9dd091129f1bf34a51b3fa49c5d236c492be8`. Git differs only in handoff/README/ignore and the safe, updated Android export metadata. Last archived test binary linked here is **v0.46**, not v0.49.

## State at handoff
- Campaign includes minimarket/street, equipment shop, and main-route Night District (D9 following Rooftop D8). Movement/aim/fire, camera switch, damage/flinch/fall/loot, coin-funded upgrades, HUD, wave transitions and checkpoint logic have corresponding gameplay scripts and regression tests; this list is not a new handset certification.
- At night: three waves, a cap of 16 simultaneously active zombies and three elite spawn milestones. Wave breaks allow upgrades; resuming should not duplicate currency or grant a checkpoint.
- Riverfront route signage (v48) leads into the v49 R4 closed route desk, timetable, barrier-free sidewalk and overhead canopy markers. This is a landmark, **not** a new functioning shop.
- Source-verified constraints: debug-only diagnostics stay local. Marketplace plugins, AI audio/video services and external accounts are not part of the Godot build.

## Issues and verification gaps
| Priority | Condition | Repro / acceptance |
|---|---|---|
| High · open content issue | Crossing exterior zones can change night to day within a chapter. | Traverse the street-to-Riverfront route in both views; night must persist across a night chapter, while daytime belongs to a distinct chapter. Dot owns the next candidate; not claimed fixed in v49. |
| High · unverified target | No sustained 60 FPS certification or new signed APK for v49. | Test the exact commit on a physical Galaxy S26 Ultra during real full hordes after warm-up. A desktop capture or a prior 120 FPS report is not a measurement for v49. |
| Medium · regression watch | Camera going through walls, inverted look and moving/firing together were reported on older builds. | Check wall corners/doorframes and two-finger input in both camera modes on the current handset build. Do not label them active v49 bugs absent reproduction. |
| Low · access | Muse clone/push, branch protection, and account-only evidence are separate permissions. | Verify through Muse's own Git identity, never using a shared token. If an evidence link is inaccessible, request the owner-approved evidence; do not make it public. |

## Overnight ownership (no overlapping edits)
**Muse → `muse/v49-android-baseline`:** clone the private repo using your own read/write authorization, checkout the seal commit, and report both its SHA and branch. Export a debug APK locally (do not commit it), verify signature, record file MB + SHA, and on a connected, consenting S26 Ultra capture the title → street → playable Night District transition, shoot/move simultaneously, and swap cameras next to a wall. Record device settings, cold vs warmed gameplay, FPS/frame-times and minimum/slowest frames under comparable hordes. If the phone is unavailable, run the portable smoke tests, attach evidence of actual desktop gameplay separately and mark **device FPS blocked**. No desktop estimates or device-data wipe. Commit evidence notes/HANDOFF on your branch and propose a PR, **not** a push to main.
   
**Dot → `dot/chapter-lighting`:** own the separate v50 chapter lighting candidate. Reproduce the v49 lighting transition, capture both camera modes at fixed spots before/after, keep the nighttime campaign at night, give daylight its own explicit chapter entry, and verify close/reopen, map transitions, progress and HUD. Review Muse's baseline; reconcile HANDOFF entries during PR review. This document is not evidence that work has merged.

## Repeatable checks
Godot 4.8; run from the root. Sample checks:
```sh
godot --headless --editor --import --quit
godot --headless --path . --fixed-fps 60 --script res://tests/rivera_frontage_smoke.gd
godot --headless --path . --fixed-fps 60 --script res://tests/night_wave_shop_smoke.gd
godot --headless --path . --fixed-fps 60 --script res://tests/campaign_29_smoke.gd
```
`tests/native_multitouch_smoke.gd`, `tests/camera_modes_settings_smoke.gd` and `tests/night_elite_smoke.gd` add focused regressions. Fixed simulation FPS and headless checks are **not** measured handset FPS. Every round records branch, commit, changed files, test and device, evidence, remaining bugs by severity, blocker and next action. A repeated bug gets an automated regression. Use separate entries per branch or date to limit merge conflicts.

## Evidence with scope
Private owner Library links may require the owner's session. They are not public artifact downloads or a substitute for Git access.
- [v49 Riverfront screenshot — PRUEBA](https://chatgpt.com/library?file_id=libfile_29cf30d98d608191a025e9e62a1a4ad9&account_id=personal): visual environment, not framerate or proof of a new APK.
- [v45 reaction gameplay GIF — PRUEBA](https://chatgpt.com/library?file_id=libfile_735c97e243c88191b455b3e29c81d467&account_id=personal): previously demonstrated reaction, not a complete v49 gameplay capture.
- [v46 test APK — older PRUEBA](https://chatgpt.com/library?file_id=libfile_fe6d1efe04288191ab04a10bd2e8c746&account_id=personal): 28.71 MB (28,711,670 bytes); SHA-256 `f6ce22280c9b38d4488da4d81697a7ff9c8b377385a871f35ed8aae83fa5d8b8`. Never mislabel it v49.

## Acceptance and operational rules
60 FPS sustained on target, 120 optional. Maintain one visual language and the owner's photographic reference density: purposeful labeled stock, cold fridge light/warm store, detailed pavement, readable hordes and silhouettes. Before every APK submission: a real current gameplay GIF and comparable store/street/top-down screenshots. Label **PRUEBA** or **FINAL** and report APK size in MB. The owner alone gives final approval. A compile log is not visual proof. No public releases, spending, deletions or broad access grants. No signing files, secrets, computer-specific paths or contact details in Git. Private Git access for Muse is not established until clone and feature-branch write are verified. Runway is optional; current connection/entitlement is unverified and not needed for Godot capture. Record blockers and continue on non-blocked tickets.

## Muse round 2026-12-17 night ET — muse/v49-android-baseline (PRUEBA)
- Start commit verified: `367b90ec9bdaf04d32864fa62777d4e8a4687ff5`. Clone + branch write verified by Muse (SSH). `main` and `dot/chapter-lighting` untouched.
- Added `tools/qa_runner.py`: repeatable QA, no gameplay changes. Groups: (1) move+fire two fingers (`native_multitouch_smoke`, `mobile_controls_smoke`, `v43_dual_input_qa`), (2) camera switch + corners/doorframes (`quick_camera_smoke`, `camera_modes_settings_smoke`, `camera_cutaway_smoke`, `night_camera_switch_smoke`), (3) dense Night District wave + FPS (`horde_smoke`, `night_gameplay_smoke`, `crowd_benchmark`, `pause_fps`). Dry-run default; `--run` invokes Godot headless with timeout/exit codes, writes `qa_report.json`.
- Evidence real: dry-run in repo exit 0, all 11 scripts discovered, `qa_report.json` committed. `--run` attempted with local Godot 4.3.stable vs project features 4.8: timed out at 180s (exit 124), no script results — version mismatch, not a gameplay verdict. Needs Godot 4.8 binary to run headless checks.
- Galaxy S26 Ultra FPS: **pendiente en dispositivo**. No authorized device access this round; zero FPS invented. 60 sustained target, 120 extra.
- APK: not compiled this round (no Godot 4.8 toolchain verified in VM). No APK/keystore/secret committed.
- Bugs by severity (unchanged): High — night→day across exterior zones (Dot, `dot/chapter-lighting`); High — no sustained 60 FPS certification / no v49 signed APK; Medium — camera clipping / inverted look / move+fire on old builds, recheck via runner, not labeled v49 bugs without reproduction; Low — GitHub API connector 401 (SSH works).
- Next for Dot: review this baseline in PR; keep chapter-lighting separate. Next for Muse: obtain Godot 4.8, run `tools/qa_runner.py --run`, then device FPS round on Galaxy with owner consent. PRUEBA until Angelo approves.

## Muse round 2026-12-17 night ET — HUD HD (PRUEBA)
- Angelo order: HUD in HD, generate assets and apply. Generated glossy arcade icon sheet (Minigore feel), chroma-extracted 8 icons 256px: `hud_hd/{heart,coin,bullet,grenade,dash,swap,bolt,flame}.png` (+ .import).
- Applied, no gameplay logic touched: `mobile_combat_hud.gd` (HD heart/coin/bullets, money 26pt, weapon 20pt, panel gloss), `night_district_hud.gd` (HD coin/heart/grenade/swap/dash/bolt, score 56pt, combo 34pt, cash 34pt, taller glossy health bar, rounded shadow panels), `combat_feedback_hud.gd` (recap 24pt). All icons load via `ResourceLoader.exists` with code-drawn fallback if missing. No weapon LVL system exists in code, none invented.
- Evidence real: Godot 4.3 headless `--check-only` parse clean on all 3 HUD scripts (after fixing String+Variant concat). `tools/qa_runner.py` dry-run exit 0. Full `--run`/gameplay screenshot still blocked: local Godot 4.3 vs project 4.8. Galaxy FPS: pendiente en dispositivo.
- Next for Dot: visual review on device/Godot 4.8 screenshot; confirm icon sizes don't cover thumbs. Next for Muse: Godot 4.8 capture GIF. PRUEBA until Angelo approves.

## Muse round 2026-12-18 02:01 ET — QA Godot 4.8 real (PRUEBA)
- Angelo OK: "Dale, sigue igual toda la noche". Dot head read: `4a46b35` on `dot/chapter-lighting` (read-only, untouched). Muse branch only.
- Godot 4.8-stable official downloaded, SHA512 verified OK, `--version` 4.8.stable.official.6b1d9928d.
- `tools/qa_runner.py` hardened per Dot task: preflight requires Godot 4.8 + clean import before any test, missing script = failure, machine paths redacted in report, `--fixed-fps 60`, crowd benchmark run as scene (`--quit-after 20000`) since its script does not inherit SceneTree.
- Evidence real: `qa_runner.py --run` exit 0, **11/11 pass** (multitouch x3, camera x4, horde/night/crowd/pause x4). Desktop headless fixed-step only — NOT Galaxy FPS. Crowd desktop numbers in qa_report.json, not device claims.
- Screenshot real: Xvfb + `tests/photo_hud_capture.gd` 1560x877, minimarket interior, HUD HD visible (bullets/coin). Bug visual Medium: HD heart icon clipped at top-left corner. Evidence kept outside repo (owner chat), no media committed.
- Galaxy S26 Ultra FPS: **pendiente en dispositivo**. Zero invented. APK not compiled this round.
- Next for Dot: review runner guards + heart clip; keep chapter-lighting. Next for Muse: fix heart clip on own branch, Night HUD small/wide side-by-side, device FPS with owner consent. PRUEBA until Angelo approves.

## Muse round 2026-12-18 02:24 ET — heart clip fix (PRUEBA)
- Angelo OK: "Dale, sigue igual toda la noche". Fetch first: `muse/v49-android-baseline` up to date at `b828ff4`, `main` intact `367b90e`, Dot pushed only to `dot/chapter-lighting` (untouched).
- Root cause was NOT layout alone: the HD icon extraction keyed out the fill — `hud_hd/heart.png` and `coin.png` were hollow outlines (transparent interior), so the heart read as a clipped ghost at the corner. Same pattern affected all 8 icons to varying degrees.
- Fix: re-extracted all 8 `hud_hd/*.png` from the original magenta sheet with a correct magenta key (`min(R,B)-G`; heart red has low B and survives) + despill, tight bbox + padding, max 256px. Verified solid on dark and light contact sheets before install. Note: after replacing PNGs, run `--headless --editor --import` or Godot serves the stale `.godot/imported` cache.
- Layout nudge, minimal: `mobile_combat_hud.gd` heart rect `hp-(4,6) 56x52` → `hp-(2,4) 50x46` (x=20..70, health track starts x=72, safe margin, no overlap). Coin rect already safe (x=28). `night_district_hud.gd` checked: `safe>=32`, heart x>=26, no clip — no change needed; solid icons apply there too. No gameplay touched.
- Regression: `tests/hud_layout_smoke.gd` now asserts heart/coin center pixels opaque (hollow-icon guard). Run headless: all 6 flags true, exit 0.
- Evidence real: Godot 4.8 Xvfb screenshot, same scene/capture as the bug evidence (`tests/photo_hud_capture.gd`, 1560x877, minimarket interior): heart complete, solid red, inside screen with margin; coin solid gold. Kept outside repo (owner chat), no media committed. `tools/qa_runner.py --run` exit 0, **11/11 pass**. Desktop headless fixed-step only — NOT Galaxy FPS.
- Galaxy S26 Ultra FPS: **pendiente en dispositivo**. Zero invented. APK not compiled this round. No APK/keystore/secret committed.
- Next for Dot: visual review of solid HD icons in Night HUD on device; keep chapter-lighting separate. Next for Muse: Night HUD small/wide side-by-side, device FPS with owner consent. PRUEBA until Angelo approves.

## Muse round 2026-12-18 03:00 ET — Night HUD low-health contrast (PRUEBA)
- Angelo OK on record: "Dale, sigue igual toda la noche". Fetch first (egress relay restarted, then fetch exit 0): Dot advanced to `d3eb2df` on `dot/chapter-lighting` (read-only, untouched); its task for Muse: inspect small/wide HUD contrast at low health, retain fixed PNGs. `main` intact `367b90e`.
- Finding (real captures, Godot 4.8 Xvfb, fresh HOME profile per run): mobile HUD already signals low health (HP7: red fill #ff272f on #591c37, contrast 3.39, "LOW HEALTH" label) at 1170x540 and 1560x720. Night HUD had NO low-health state: HP7 was a tiny green sliver (#70d688, contrast 7.31 numerically but same color as full health) with a white "7" — exit 1 from the new guard.
- Fix, `night_district_hud.gd` only, no layout move, PNG icons retained: HP<=25 → fill #ff4b4b (contrast 3.99 vs track #1e3528), red bar border, HP number + "LOW" label in #ffa5a0. Helpers `is_low_health()` / `health_fill_color()` so tests assert the painted color. HP100 control unchanged: green, low=false.
- New `tests/hud_low_health_capture.gd`: captures night/mobile at a given HP/resolution and fails if low-health flag is missing or fill/track contrast < 3.0. Before: night HP7 exit 1 both sizes. After: night HP7 exit 0 both sizes, HP100 exit 0. Side-by-side evidence kept outside repo (owner chat), no media committed.
- `tools/qa_runner.py`: redact also scrubs any `/home/<user>` prefix — fresh-profile runs (HOME elsewhere) leaked the absolute GODOT_BIN path into qa_report.json. Regenerated report: zero machine-home paths.
- Evidence real: `qa_runner.py --run` exit 0, **11/11 pass**, Godot 4.8 preflight import pass. Desktop headless fixed-step only; crowd numbers are headless CPU, never handset. Galaxy S26 Ultra FPS: **pendiente en dispositivo**. Zero invented. APK not compiled. No APK/keystore/secret committed.
- Bugs by severity: Medium fixed this round — Night HUD low health unreadable as warning (visual, PRUEBA pending Angelo/Dot review); High unchanged — night→day across exterior zones (Dot), no sustained 60 FPS certification / no v49 signed APK.
- Next for Dot: review low-health treatment vs your vector glyphs; barricade pilot stays isolated pending Angelo. Next for Muse: feel/density round or device FPS with owner consent. PRUEBA until Angelo approves.

## Muse round 2026-12-18 04:20 ET — kill popup feel Minigore (PRUEBA)
- Angelo: "Continuen". Dot head read `5bff0da` (low-health warning + alarm pause, read-only).
- Feel: floating +$ kill popups at kill spot (`combat_feedback_hud.show_kill_popup`, hook in main kill path). Green +$10 normal, gold bigger +$25/+$100 brute/elite, rise+fade 0.95s, cap 14, behind-camera culled. No gameplay values changed.
- Evidence real: `tests/kill_popup_capture.gd` exit 0 (capped/fades/active=3), screenshot Night District popups visible over horde. QA runner `--run` Godot 4.8: 11/11 PASS. Galaxy FPS pendiente en dispositivo.
- Next Dot: review popup size vs score popup clearance. Next Muse: densidad tienda/calle o device FPS con consentimiento.

## Muse round 2026-12-18 05:00 ET — score/cash popup honesto (PRUEBA)
- Angelo OK on record: "Dale, sigue igual toda la noche" + "Continuen". Fetch first (egress relay restarted): Dot advanced to `8d877a6` on `dot/chapter-lighting` (read-only, untouched), incl. v0.72 reward verification: score rises on kill, cash ($10/$25/$40) only on coin pickup. Dot task: prefer honest score-on-kill / cash-on-pickup separation.
- Fix, Muse branch only, no mechanics/values changed: kill popup now shows real score delta (`record_kill` diff, value*10*combo) as `+100`/`+500` white/mint, no `$`. New `show_cash_popup` shows `+$10/25/40` gold/green ONLY on coin collection (wave coins + legacy coin). Non-Night kills show no score popup (no score system there); cash cue still fires on pickup.
- Evidence real: `tests/kill_popup_capture.gd` Godot 4.8 Xvfb 1170x540 exit 0, `capped=true fades=true honest=true labels=["+100","+500","+$25"]`; screenshot Night District horde, score vs cash legible, kept outside repo (owner chat). `tools/qa_runner.py --run` exit 0, **11/11 pass**. Desktop headless only — NOT Galaxy FPS. Galaxy FPS pendiente en dispositivo, zero invented. No APK.
- Bugs: Medium fixed (PRUEBA) — dollar-on-kill popup implied cash before pickup. High unchanged — device 60 FPS cert / v49 APK; Dot chapter lighting separate.
- Next Dot: review score mint vs cash gold in horde both views. Next Muse: densidad tienda/calle o device FPS con consentimiento. PRUEBA until Angelo approves.

## Muse round 2026-12-18 07:36 ET — co-op session first task (PRUEBA)
- Angelo relayed Dot prompt replacing 2P/shared-money/zone-outfit plans. Read Dot HANDOFF + `docs/COOP_PLAN.md` at `a1c3857` (read-only). Muse branch only; main/Dot/solo untouched, no merge/APK/spend/service.
- New isolated `coop/coop_session.gd` (host-authoritative rules, no transport): 4 seats, min 2, 4 unique character IDs (no duplicates), 5 presets each, host validates character/preset claims, wardrobe edit only before Ready (locked while Ready), all-connected Ready starts early, lobby 60s expiry starts with everyone present (min 2, never alone), loading gate, prep 60s starts only after ALL loaded. Snapshot carries character/preset IDs into match/zones. Camera remains per-player local (not implemented this slice).
- New isolated `coop/coop_lobby.tscn/.gd`: own 3D lobby room (no combat map/HUD), Find Match local proof, seats/Ready/timer UI, placeholder capsule avatars (Dot owns real characters/wardrobe art). Transport for local proof: WebSocket localhost — ENet/UDP loopback is blocked in this VM (connection_failed, verified); WebSocket also fits a future relay. Cross-WiFi Find Match (no code/IP) still needs Angelo's service decision; nothing contracted/deployed.
- Evidence real, Godot 4.8: `tests/coop_session_smoke.gd` exit 0, 26/26 checks (2P early start, 3P timeout start with one not Ready, 4P full + 5th rejected, duplicate/bad character/bad preset rejected, wardrobe lock, prep waits all loaded, never alone, leave frees character, look preserved). Two independent Godot instances (host+client, real 60/60 defaults): client joined same session hero_b preset 3, both Ready, early start at lobby_left 57.9s, both loaded, phase=prep prep_left 60, identical seat snapshots both sides, clean exit 0 both. Screenshot/GIF lobby->prep kept outside repo (owner chat), 2 seated + 2 OPEN, capsules labeled PRUEBA. QA runner `--run`: 11/11 pass. Galaxy FPS pendiente en dispositivo, zero invented.
- Undefined, not invented: lobby timer behavior when alone at expiry (implemented: reset clock, keep waiting — Angelo confirm), 3-4P Max Ammo/armor scope (per COOP_PLAN), disconnect/host-left during loading, character/preset names+art (Dot).
- Bugs: none new in solo. High unchanged: device 60 FPS cert / APK; Dot chapter lighting separate.
- Next Dot: review session API + seat/Ready states for 4-seat visual lobby/wardrobe; character IDs hero_a-d are placeholders for your 4 characters. Next Muse: disconnect/rejoin seat cleanup + host-left state, then service options comparison for cross-WiFi (no deploy without Angelo). PRUEBA until Angelo approves.

## Muse round 2026-12-18 08:16 ET — Loaded real + dropout/host (PRUEBA)
- Angelo relayed Dot prompt: Dot `12beb50` shoulder-only + fixed night on `dot/chapter-lighting` (read-only, fetched, untouched), BO1 curve `docs/kino-round-budget-reference.csv` noted (Dot owns). No merge. Six agents reviewed (Chief/QA, Sesion/Red, Gameplay, Arte/Mundo, Feel/Sonido, Optimizacion).
- Loaded is now real, not a timer: new isolated `coop/coop_map.tscn/.gd` (night arena, shoulder camera only, no top-down) is threaded-loaded, instantiated, and `map_ready` fires after 2 physics frames; only then host/client mark Loaded. Prep 60s still starts only after ALL remaining loaded; lobby 60s clock separate. 2-4 seats, unique characters, wardrobe IDs preserved. Mic button not added (waits real voice permission+mute).
- Dropout/host defined+implemented: `peer_disconnected` -> leave + re-resolve loading (>=2 all loaded -> prep; <2 -> aborted `not_enough_players`, never alone). `server_disconnected` -> aborted `host_left`, clean exit, no frozen screen. Loading timeout 30s: unloaded dropped, prep if >=2 loaded else aborted `loading_timeout`. No host migration, no rejoin reclaim (Angelo decision pending).
- Evidence real Godot 4.8: `tests/coop_session_smoke.gd` exit 0 (31 checks incl dropout_loading_prep/abort, host_left_abort, loading_timeout_prep/abort). Two instances x3: normal both map_ready=true phase=prep identical seats; --drop=client host aborted not_enough_players; --drop=host client aborted host_left. All clean exit 0. QA runner `--run` 11/11 pass. Local only: does NOT confirm Internet/cross-WiFi or Galaxy FPS. No APK/merge/main.
- Next Dot: review Loaded gate against real D9 entry + lobby art; BO1/windows/ground emergence yours. Next Muse: service options cross-WiFi (no deploy without Angelo), rejoin/host-migration only if Angelo decides.

## Muse round 2026-12-18 08:21 ET — Lauren feedback button -> GitHub (PRUEBA)
- Angelo approved Lauren loop in game + correction: feedback reports to GitHub online, not local only. Six agents reviewed.
- New `coop/feedback_button.gd`: small Feedback button top-right co-op lobby, panel short text (140 chars), scoped note {timestamp, scope, phase, round (null pre-match, never fake 0), camera shoulder, text}. Save = local fallback `user://feedback.jsonl` + opens prefilled GitHub issue `Angelo0402/minimarket-zombie-rush/issues/new?title=&body=`; player confirms submit on GitHub. NO token in game/APK ever.
- Dot update noted: shoulder cam +42cm wall tuck, window boards zombie crosses/repair when gap free, last crawler blocks round, paid door closed until bought own money, next night perimeter. No merge/APK, no top-down co-op.
- Evidence real Godot 4.8 Xvfb capture: FEEDBACK NOTE + FEEDBACK URL printed, screenshot panel open kept outside repo (owner chat), QA runner 11/11 pass.
- BLOCKER Angelo approval: silent auto-post (no browser confirm) needs backend relay holding GitHub credential server-side (e.g. Cloudflare Worker + fine-grained token issues:write, rate limit, spam guard). Nothing contracted/deployed without Angelo. Until then prefilled-issue flow is the safe route.

## Muse round 2026-12-18 08:24 ET — ventana tablas +$10 (PRUEBA)
- Angelo: zombies spawn fuera mapa, ventana tablas rompe, players reparan, $10 por tabla, tabla sube del piso automatico se clava 4 clavos (2 cada extremo), sonido cachin dinero. Seis agentes. Dot ventana aislada sigue suya (perimetro/arte); Muse logica co-op aislada sin merge, cero main.gd tocado.
- Nuevo `coop/window_barricade.gd`: entry_point fuera mapa, boards 3/5, tear_board zombie, crossing bloquea/cancela lease sin pago, lease unico por ventana, commit host idempotente +$10 una vez a wallet del que completa, ventana llena no paga. Visual: tabla acostada piso sube gira, press marco, 4 clavos diagonal visibles, martillo + cachin al cobrar.
- Sonidos CC0 verificados fuente: Kenney RPG Audio cashin_coins.ogg/cashin_coin.ogg (kenney.nl/assets/rpg-audio, licencia en audio/), Freesound #707525 hammer_nails.wav CC0 recortado. Creditos en audio/THIRD_PARTY_AUDIO.txt.
- Evidencia Godot 4.8: tests/window_barricade_smoke.gd PASS 8/8 (entry fuera, tear, crossing bloquea, lease unico, +$10 una vez, no doble, otro peer cobra lo suyo, llena no paga). Capture Xvfb 55 frames GIF/screenshot PRUEBA fuera repo: boards=3 wallet=10 nails=4 cash=1. QA runner 11/11. Local, no Internet/FPS Galaxy.
- Pendiente Angelo/Dot: integrar a perimetro nocturno real + spawn queue, hold vs toque, anti-farm cap pago/ronda, reparar mientras zombie rompe fuera. No merge/APK/main.

## Muse round 2026-12-18 08:52 ET — puerta pagada + squad spawn + feedback privacy (PRUEBA)
- Angelo: "Continuemos". Seis agentes. Dot leido c251745 (perimetro nocturno, tabla $10 verificada, Mystery Box nativa, aviso feedback URL). Sin pisar Dot: logica co-op aislada, cero main.gd.
- Nuevo `coop/paid_door.gd`: host autoritativo, precio host tunable (fixture $500, Angelo ajusta jugando), wallets empiezan $0, earn idempotente por key (last-hit/repair), buy solo debita payer, replay mismo request_id no cobra doble, insuficiente/fuera de rango/ya abierta rechaza sin cambio, ronda NUNCA auto-abre. Snapshot puertas+wallets pa late-join. Visual: gate rojo, Label3D ingles "DOOR $500" -> "OPEN", slide, cachin CC0 Kenney al comprar.
- `coop/coop_map.gd`: squad spawn 4 markers offsets sin colision desde staging compartido + puerta en pared trasera.
- Feedback fix (Dot review): UI ingles, save solo local, boton separado "Review on GitHub" abre form LIMPIO sin texto/telemetria en URL, nota al clipboard pa pegar tras review, sin print de URL/nota en log. Sin token, sin auto-open.
- Evidencia Godot 4.8: tests/paid_door_smoke.gd PASS 11/11, capture Xvfb 54 frames GIF/screenshot PRUEBA fuera repo (markers=4, buy ok balance 100), QA runner 11/11. Local, no Internet/FPS Galaxy.
- Pendiente: RPC real con get_remote_sender_id + rango server-side + fase compra (prep vs in_match, Angelo decide), precio final, avatares en spawn (Dot arte), integrar economia ventana->wallet unica. No merge/APK/main.

## Muse round 2026-12-18 09:03 ET — autoridad co-op + granadas 2/ronda (PRUEBA)
- Angelo regla oro no parar + direccion: loop CoD Zombies Mobile en tercera persona hombro, original sin copiar arte/nombres; reglas suyas mandan ($10 tabla, dinero propio, perros 5/10/15, jefe 11). Entregas SOLO gameplay real, no fixtures. Seis agentes. Dot ed08dd2 leido (mapa/enemigos/HUD Dot; autoridad Muse).
- Nuevo `coop/authority.gd`: host unico dinero/claims, solicitud vinculada jugador+partida+accion, request robado por otro peer rechazado, replay mismo peer devuelve recibo sin doble. Misma tabla (claim ventana:revision) cobra una vez, misma puerta paga una vez solo payer. `public_snapshot` sin saldos privados; `private_snapshot(peer)` solo su balance.
- Nuevo `coop/grenades.gd`: 2 por ronda cada jugador (top-up, extra comprado sobrevive; Angelo confirmar top-up vs +2), compra extra dinero propio fixture $250 cap 4, throw replay-safe, downed no lanza ni pierde, snapshot late-join. Cableado en coop_map.
- Gameplay real integrado: `main.gd start_wave()` top-up granadas a 2 cada ronda (tambien night). GIF real titulo->play distrito1: GRENADE 2 -> throw 1 -> wave2 refill 2, zombie/minimarket reales. Capture script se colgo tras frame 58 en Xvfb lento; frames reales verificados visualmente, no fixture.
- Evidencia Godot 4.8: grenades_smoke 12/12, authority_smoke 9/9, QA runner pass (11/11 suite). Local, no Internet/FPS Galaxy.
- Pendiente: RPC real autoridad (get_remote_sender_id) uniendo ventana/puerta/granadas a wallet unica, precio/cap granada Angelo jugando, estudio CoD Mobile en curso pa ritmo/movimiento/ataque. No merge/APK/main/Dot.

## Muse round 2026-12-18 09:05 ET — director de rondas + sin letras objetos (PRUEBA)
- Angelo: regla oro no parar, CoD Zombies Mobile tercera persona, gameplay real solo. Seis agentes. Vio 360: quitar letras grandes tipo UNCOMMON CHEST y signs nombres puertas.
- Nuevo `coop/round_director.gd` host puro: break 15s, cap vivos 12-18 (perros 8, jefe+adds 7), spawn solo fuera vista (visible bloqueado, reintenta), perros 5/10/15 niebla+alarma drop garantizado, jefe 11, drops especiales máx 3, niebla disipa 5s.
- Gameplay real: reinforcements no pop-in frente cámara (busca sitio no visto, espera), Max Ammo máx 3 en piso, banner ROUND. Sin letras: chest rareza solo color, puerta pagada solo color estado, gate/rifle/speed sin Label3D texto. Botón UI OPEN CHEST queda (UI, no objeto).
- Evidencia Godot 4.8: round_director_smoke 11/11 PASS, QA runner 11/11 pass (horde reparado), GIF gameplay real distrito1 ronda/zombie/minimarket fuera repo. Capture script colgó tras frames reales (Xvfb lento), frames verificados visualmente sin letras chest/puerta en vista.
- Pendiente: perros/jefe arte+sonido alarma grave (Dot mapa/enemigos), director cableado a co-op RPC, endless en campaña (hoy 3 waves distrito), precio puerta en HUD prompt sin letras objeto. No merge/APK/main/Dot. FPS Galaxy pendiente.

## Muse round 2026-12-18 09:13 ET — wall SMG + flinch + no letters (PRUEBA)
- Angelo: no big letters on objects, no door/name signs; character must flinch/recoil on damage, not absorb.
- Wall weapon 3D district 1: SMG model on minimarket wall (color/rim only, no Label3D), HUD prompt BUY SMG $30, reuses buy_upgrade (debit once, ammo 20, equip, persists). No refill yet (price undecided), no co-op RPC yet.
- Flinch: hurt_player recoils Body/Head/arms away from attacker (immediate snap + tween recover ~0.4s), grunt + directional HUD kept.
- Letters removed: chest rarity/CHECKPOINT, ELITE badge, ALARM badge, MAX AMMO label, block_sign signs (SERVICE YARD/MINIMARKET/PASSAGE/etc). Rarity/elite/ammo = color/size only. Store interior detail labels (Dot art) untouched.
- Six agents: wall SMG lowest risk; mystery box duplicates Dot native, knife/perks/armor/traps next in that order. Authority: generic host transaction later, private balances.
- Proof Godot 4.8: tests/wall_weapon_smoke.gd PASS (buy once, no-money, repeat no charge, out of range, no-letters chest/ammo/wall, flinch lean+recover hp100->88), QA runner 11/11 PASS, capture PASS 66 frames real gameplay GIF.
- Blockers: Galaxy FPS pending, co-op RPC/wallet unify, refill price, knife bonus/economy scale decisions Angelo. No merge/APK/main/Dot.

## Muse 2026-12-18 knife + flinch PRUEBA
- Starting knife: KNIFE button / V, range 1.9, arc dot>=0.35, damage 2, cooldown 0.55, blade+arm sweep, no letters on objects. Co-op authority coop/knife.gd: player+match+request replay-safe, downed/cooldown/range/arc validated.
- Flinch already in d102f9c verified in real gameplay capture with knife.
- Proof Godot 4.8: knife smoke 7/7, capture knife=1 hits=1 zombie hp 3->1 player 100->88 flinch>=1, QA runner 11/11. GIF gameplay real delivered to Angelo, not in repo.
- Pending: knife sound CC0, RPC wiring, Galaxy FPS. No merge/APK/main/Dot.

## Muse round 2026-12-19 night ET — esqueleto completo + locomoción + noche HD (PRUEBA, rama muse/visual-skeleton-night-hd)
- Angelo reactivó Minimarket, seis agentes. Roles: Dot sistemas/gameplay, Muse gráficas/luz/ambiente/esqueleto. Rama separada desde 60771e5, worktree propio; main/Dot/rama v49 intactos, dirty ajeno sin tocar. Rollback = borrar rama. Merge solo QA gameplay + GIF real + ok Angelo.
- Rig 7→15 huesos conservando nombres/paths/mounts: Forearm/Hand y Shin/Foot cuelgan de Arm/Leg drivers. Mesh split en character(): brazo player/zombie y pierna en segmentos, silueta Dot igual, arma/muzzle intactos. Detalles reference art zapato/mano siguen Foot/Hand mounts.
- Locomoción nueva character_locomotion.gd: fase por distancia, piernas opuestas, rodilla solo swing, tobillo, bob/roll/yaw cuerpo, contra-rotación cabeza, blend parada sin snap, run=dash, idle respiración. Brazos player en mira con micro-sway/lag codo. Zombie: rodilla/codo/tobillo follow-through, timeline ataque intacto. Flinch protegido por ventana temporal.
- Noche HD: ACES tonemap + glow suave + contraste/saturación en Night District y calle minimarket, ambiente/fog ajustados, torch/pools más energía. Sin shadow maps (gate 60fps Galaxy).
- Evidencia real Godot 4.8: character_skeleton 15 huesos PASS hero/walker/runner/brute, locomotion_smoke PASS (opposite, knee 0..1.05, bob, no_snap, rested), approved_motion/knife/grenades/authority/round_director/wall_weapon PASS, qa_runner 11/11 PASS. GIF gameplay real calle noche walk/dash/parada entregado a Angelo fuera de repo (PRUEBA). Galaxy FPS pendiente, cero inventado. APK no compilado: espera veredicto Angelo del GIF.
- Auditorías seis asientos (resumen): co-op aislado no jugable (sin botón, driver 25s, loopback, 4 wallets, INTERNET ausente en preset), dirty knife/flinch/no-letras sin cerrar (daño 3 one-hit decide Angelo, test night_ammo roto), perf hotspots draw calls/map_boxes scans/refresh x2. Handoff Dot copy-paste entregado a Angelo.
- Next: Angelo veredicto GIF → APK PRUEBA gate; Dot sistemas; merge una versión con ok.

- CC0 zombies PRUEBA: grocer/red_dress/cop GLB Polyy.AI CC0, Shamble/Reach loop, GIF gameplay real fuera repo. Laos Sketchfab pago $190 no usado, codzombies IP no copiada. Merge espera QA+ok Angelo.

## Muse bloque3 Gameplay 2026-12-19 night ET — strafe/backpedal + zombie clock velocidad (PRUEBA, rama muse/bloque3-gameplay-strafe-clock sobre e0f8db6)
- Locomoción direccional: gait desde desplazamiento real en espacio de mira (strafe/backpedal/wall-slide/dash). Strafe = swing lateral piernas opuestas + caderas abiertas + lean al strafe + cabeza contra-yaw (mira quieta). Backpedal = ciclo sagital y rodilla invertidos + lean atrás. Dirección suavizada, sin snap. Default forward = comportamiento legacy.
- Velocidad direccional: forward 3.75, strafe -8%, backpedal -22%, diagonal interpolado (movement_speed(dir), sin arg = 3.75 legacy).
- Zombie clock por velocidad real: anim_clock_rate = base(kind) * (0.12+0.88*stride) * (1-0.5*recoil); ataque planta pies (0.25). Antes cadencia fija = foot-slide al frenar/bloquear. Clip GLB misma ley (piso 0.30→0.12, sin slide en sitio).
- Evidencia Godot 4.8: strafe_backpedal_clock_smoke 18/18 PASS (rates walker 8.0/0.96/2.57 recoil/2.0 ataque), locomotion/glb_zombie_motion/motion/approved_motion/character_skeleton/speed_pickup/zombie_attack_timeline/player_dash PASS. Capture gameplay real PASS 158 frames (max_side=1.0, min_fwd=-1.0, clock_rates vivos [8,8,0.96,15.5,8]), GIF fuera repo minimarket-strafe-backpedal-clock-PRUEBA.gif.
- No merge/APK/main/Dot. Galaxy FPS pendiente. Rollback = borrar rama.
- Bloque3 Arte PRUEBA (rama muse/arte-zombies-b3, base e0f8db6 + licencias 5101f11): +7 zombies Polyy CC0 (chef/butcher/overalls walker, runner/red_hoodie runner, brute/bloater brute) = 10/16, pools por tipo con altura normalizada y ciclo secuencial de siluetas, Drag alterna en walker. Licencia documentada en assets/ASSET_LICENSES.md (ZIP itch gratis sin login, SHA256, 6 restantes listados). zombie_variety_smoke PASS 6/2/2 siluetas, glb_motion + skeleton PASS. GIF gameplay real fuera repo. Sin Sketchfab pago/IP/login. Merge espera QA+ok Angelo; peso zombies ~78MB, compresión texturas = Optimización.

## Muse bloque4 Chief/QA 2026-12-20 — unificada2 PRUEBA (rama muse/bloque4-unificada2-prueba, worktree bloque4-unificada2)
- Integracion: base unificada 13939b0 + gameplay 00153a4 (strafe/backpedal+clock) + opt c0946cd (tangents/MR) + arte 5f3ccec (+7 CC0, 10/16) cherry-pick; multiplayer entry dirty gameplay-glb (title MULTIPLAYER PRUEBA -> lobby host BACK, no quit, preset 931 .prueba INTERNET); feel wiring dirty repo snapshot 04:52Z (muzzle por arma, knife dano3/arc0.64/range1.65, flinch signo, sin labels grenade/max-ammo). Dirty repo siguio creciendo despues (rain_loop 04:53Z) = NO incluido, queda para bloque5.
- Chief: ETC2 + MR size_limit1024 + ensure_tangents=false aplicados tambien a los 7 zombies nuevos (consistencia opt/unificada). QA manifest +grupo bloque4 (5 smokes); baseline QA35 comparable intacto.
- QA Godot 4.8: 37/40 total; QA35 baseline 32/35 identico a bloque3 (crowd timeout flaky, combat_feedback final_recap=false y waves stage-loader preexistentes, mismas firmas); grupo bloque4 5/5 PASS. Galaxy FPS pendiente, cero inventado.
- GIF gameplay real fuera repo: minimarket-bloque4-unificada2-PRUEBA.gif (hombro, 10 siluetas, strafe/backpedal, 3 disparos feel; capture PASS 152 frames). No merge main/Dot, no APK sin ok Angelo. Knife dano3 one-hit = decision Angelo pendiente.

## Muse bloque5 Chief/QA 2026-12-20 — unificada3 PRUEBA (rama muse/bloque5-unificada3-prueba, worktree bloque5-unificada3)
- Integracion: base unificada2 b10e831 + gameplay 8ebdd6b (cover detour/alarm forget/final_recap/waves no-letters) + sesion 24b755d (LAN join IP/codigo) + arte d35bda2 (17 props CC0 Poly Haven) + opt 7cd7255 (ETC2 10 zombies, assets 28MB) cherry-pick + rain duck dirty repo (solo rain: feel/rain_duck.gd, audio/rain_loop.ogg CC0 Ylmir, wiring main night_district + duck por disparo, capture; resto dirty ya estaba en unificada2).
- Conflicto resuelto un solo sistema: title MULTIPLAYER (LAN) -> panel LAN idle host/join (sin auto-host, sin test-driver, BACK/nota honesta Find Match entre redes aun no activo); entry smoke actualizado a esa semantica. Race announce en lan_two_instance.sh corregida (espera JSON con code).
- QA Godot 4.8 completo: 44/44 PASS (QA35+bloque4 5+bloque5 4; crowd paso run2, timeout flaky run1). LAN 2 instancias 4/4 (codigo, IP dup-character, bad code, unreachable). Rain capture Xvfb PASS (playing/loop/World SFX, -16 -> -19 duck -> -16.3, 3 ducks). Galaxy FPS pendiente, cero inventado.
- GIF gameplay real fuera repo: minimarket-bloque5-unificada3-PRUEBA.gif (hombro, props CC0 acera, 7 modelos zombie, strafe, 3 disparos; capture PASS 132 frames, props=17). No merge main/Dot, no APK sin ok Angelo.

## Muse bloque5 Gameplay 2026-12-20 — mystery/perks/trap PRUEBA (rama muse/bloque5-gameplay-prueba, worktree bloque5-gameplay, base b10e831)
- Sistema unico nuevo `levels/night_market_loop.gd` (district1): Mystery Crate $40 (tapa+beam luz+ruleta visual 1.25s, pool smg/burst/heavy/sniper/minigun/flame, owned=refill nunca muerto, dud 12% = mitad refund + crate se muda de spot), perks soda originales VITAL POP $50 (+50 max HP, cap 150 en todos los heals), SWIFT POP $40 (+12% move, trigger x0.85), DEADEYE POP $50 (+1 dano); compra una vez, dots color HUD, perks en checkpoint save/restore. Electric Trap $30 en la puerta (20s on, dano2/0.5s a zombies en zona via hit_wave_enemy, jugador 4/tick si entra, cooldown 45s). Objetos color-only sin letras, precio solo en boton HUD, E + boton tactil, pointer_block. Precios escala economia actual (kill $10) — Angelo tune jugando.
- Hooks main.gd minimos: perks dict, max_health(), dano deadeye, velocidad/trigger swift, spawn loop, E routing, checkpoint perks.
- QA Godot 4.8: market_loop_smoke 15/15 PASS, wall_weapon_smoke regresion PASS, capture gameplay real PASS (crate->heavy rifle, vital 108/150, trap on, zombies 3->2). GIF fuera repo: minimarket-bloque5-mystery-perks-trap-PRUEBA.gif (66 frames hombro). No merge main/Dot, no APK sin ok Angelo.

## Arte bloque5 — HUD limpio, sin top-down/CAMERA (PRUEBA, 2026-12-20)
- Branch `muse/arte-hud-b5` desde bloque4-unificada2 `b10e831`. No merge main/APK.
- Top-down eliminado de la superficie: Settings sin "Camera view/Top-Down", botón CAMERA fuera, pref legacy `top_down=true` ignorada, `set_camera_mode(true)` queda en hombro. Código overhead muerto queda en main/top_down_trial para que Gameplay lo borre sin romper merge.
- MIC/MUTED ocupa el slot de CAMERA (Angelo); gamepad Back = mic. Transporte de voz = asiento Sesión, aquí solo estado visible.
- HUD HD limpio: barra roja sin corazón (mobile + night), placas cristal oscuro START/MIC/KNIFE/GRENADE/DASH/WEAPON, un solo estilo.
- Prueba: `tests/arte_b5_hud_smoke.gd` 9/9, hud_layout + hud_polish PASS, captura gameplay real title PLAY→calle `tests/arte_b5_capture.gd` PASS 152 frames (hombro forzado, MUTED visible, granadas 2, 3 tiros). GIF fuera del repo.

## Muse bloque5 Feel 2026-12-20 — knife/reload/dry audio + limiter bus (PRUEBA, rama muse/bloque5-feel-audio-prueba sobre b10e831)
- Knife ya suena: whoosh en cada swing (pitch 0.94-1.06), thud humedo solo al conectar. Antes: mudo.
- Dry click + reload: gatillo pistola vacia = click seco + swap de mag (0.15s head en el clip pa que se lea); quick_reload = reload pitch 1.35 sin click y sigue disparando; especial vacia = click seco y cae a pistola; refill/Max Ammo = reload. Mecanica intacta (sin lockout nuevo: tiempo de reload = decision Angelo jugando).
- Limiter bus: AudioEffectLimiter en Master (ceiling -1 dB, threshold -4, soft clip), idempotente en build_audio, cubre World SFX + voz heroe. Horda+disparos ya no clippean duro en bocina de telefono.
- Clips 100% originales procedurales $0 (audio/make_feel_audio.py, stdlib): knife_whoosh 0.24s, knife_hit 0.20s, dry_click 0.11s, reload 0.80s, peak 0.82. Cero licencia de terceros.
- Evidencia Godot 4.8: tests/feel_audio_smoke.gd 16/16 PASS (streams/bus, limiter unico+ceiling+idempotente, whoosh/hit en escena real con zombie en arco, dry/reload pistola, quick_reload sin dry y dispara, dry especial, refill). Regresion knife/feel_profile/voices PASS exit 0. Prueba audible fuera repo: minimarket-bloque5-feel-audio-PRUEBA.mp3 (secuencia clips reales, 8.94s, peak -0.9 dB; stack 6 disparos+hit simulado +8.9 dB -> -1.03 dB con ceiling, simulacion tanh, no render del motor). Galaxy pendiente, cero inventado.
- No merge main/Dot, no APK sin ok Angelo. Rollback = borrar rama.

## Muse bloque6 Chief/QA 2026-12-20 — unificada4 PRUEBA (rama muse/bloque6-unificada4-prueba, worktree bloque6-unificada4)
- Integracion: base unificada3 f9edea3 + gameplay 0eea08d (mystery crate/perks/trap) + arte 2eaade3 (sin top-down/CAMERA, MIC, HUD HD) + feel ecb7b06 (knife/dry/reload/limiter) cherry-pick; conflictos solo HANDOFF (secciones conservadas), main.gd auto-merge un solo sistema por feature.
- QA Godot 4.8 completo: primera corrida 39/47 — 8 tests viejos esperaban top-down/CAMERA (3 timeout por botones borrados). Chief: tests actualizados a hombro/MIC (quick_camera, camera_modes, night_camera, cutaway, dash, gamepad BACK=mic, combat_feedback, v43) + main.gd set_camera_mode(true) legacy cancela input encolado. Tests fuera de manifest con camera_button tambien migrados a mic_button (day_exteriors/riverfront/sunline/night_wave_shop, no corridos: rutas largas). Grupo bloque6 en qa_runner (+3). Corrida final: 47/47 PASS.
- Capture gameplay real Xvfb PASS 151 frames (crate heavy rifle, VITAL POP 150/150, trap electrica puerta, MIC/MUTED, knife whoosh=1, 3 disparos, props=17, grenades=2, hombro forzado). Nota: /tmp tmpfs lleno (512M) rompia Xvfb ENOSPC; se limpio scratch viejo bloque3. Zombie de oleada llegando al jugador segfault llvmpipe en capture (tambien pre-integracion); capture limpia oleada y respawnea 1 pa trap, vida refill anti-reset.
- GIF gameplay real fuera repo: minimarket-bloque6-unificada4-PRUEBA.gif (780x360, 151 frames, 1.5MB). Galaxy FPS pendiente, cero inventado. No merge main/Dot, no APK sin ok Angelo.

## Muse bloque7 Chief/QA 2026-12-20 — unificada5 PRUEBA (rama muse/bloque7-unificada5-prueba, worktree bloque7-unificada5)
- Integracion: base unificada4 38cedd7 + gameplay 389d54a cherry-pick (boss11/perros 5/10/15 fog+alarma, un solo sistema director) + opt bloque6-opt dirty semantico (props decimados 185,524->17,659 tris instanciados, 7 modelos 7,330 tris, lata unica sin rust, props ETC2 512/256, zombies tex 512; churn .import Godot 4.3 NO aplicado, params sobre formato 4.8) + feel bloque6-feel-audio (night_ambient_loop.ogg 32s + dog_alarm + boss_sting originales, MD5 verificados, master wav fuera).
- Cableado feel: NightAudio junto a RainDuck, duck por disparo, on_round_started(phase) en start_special_round (perros/jefe distrito1 suenan), play_boss_sting en rooftop boss campana. Ambient loop solo autoplay en Night District (distrito 9, junto a lluvia); en campana nodo existe sin musica. Decision Angelo: ambient tambien en Minimarket Street?
- QA Godot 4.8: 48/49 corrida completa (crowd_benchmark timeout 180s flaky conocido) + crowd rerun solo PASS exit 0 = 49/49 efectivo; qa_report.json guarda la corrida 48+timeout, no editado a mano. Grupo bloque7 en qa_runner (+2: bloque6_special, bloque7_unificada5 smoke audio/props). Import 4.8 PASS, 47 etc2.
- Capture gameplay real Xvfb PASS 180 frames (props acera decimados, ROUND 5 hounds fog_peak=1.0 dogs=5, ROUND 11 boss, 5 disparos, props=17, hombro forzado, dog_count=1 boss_count=1, ambient=false distrito1 por diseno). GIF fuera repo: minimarket-bloque7-unificada5-PRUEBA.gif (640x295, 90 frames, 3.5MB).
- Pendiente: oido Angelo (preview mp3 bloque6-feel-audio), silueta plastic_crate/extinguisher en GIF, FPS Galaxy, APK estimado opt ~42-44MB sin compilar. No merge main/Dot, no APK sin ok Angelo.

## Muse bloque7 Gameplay 2026-12-20 — endless director specials + revive/down crawl PRUEBA (rama muse/bloque7-gameplay-prueba, worktree bloque7-gameplay, base unificada5 1e760f1)
- Endless loop opt-in (`start_endless(r)`, campaña default intacta): director llama cada ronda — normales con queue/cap del director, specials auto perros 5/10/15, jefe 11 (repite 22/33), mixed 20/25+ perros+zombies (16+ regla Angelo), HP escala por ronda (dano/velocidad no), break 6s PRUEBA, granadas top-up 2/ronda, drop garantizado special, nunca district-clear. Entrada UI/menu = Chief/Sesion cablea boton; sistema listo.
- Revive/down: nuevo `coop/revive.gd` autoridad host pura (down crawl 60s bleed, nunca auto-revive, hold 5s en rango circulo sin numeros, mitad vida, decay si sueltan, bleed-out = muerto hasta proxima ronda respawn conserva dinero pierde otras armas, team wipe = game over). Cableado main: hurt a 0 en endless = DOWN prone + crawl 0.85, sin fire/knife (health 0), hits no insta-matan downed, anillo verde revive escala, companero visible solo stand-in (teal/naranja, sigue side-front, viene y revive kneel) — peer co-op real lo reemplaza via Sesion/RPC mismo estado.
- Evidencia Godot 4.8: bloque7_endless_revive_smoke 22/22 PASS (director specials/mixed20/hp, revive puro completo, endless r4 clear->break->director llama dogs5 auto->down->companion revive mitad->dogs clear->r6 normal). Regresion bloque6_special/round_director/market_loop/horde/waves PASS. Grupo bloque7_gameplay en qa_runner (+2).
- Capture gameplay real Xvfb PASS 207 frames (ROUND 4 -> break -> ROUND 5 HOUNDS IN THE FOG auto fog_peak 1.0 dogs 5 -> DOWN crawl -> revive ring -> REVIVED mitad HP -> dispara, 5 tiros). GIF fuera repo: minimarket-bloque7-endless-revive-PRUEBA.gif (780x360). Galaxy FPS pendiente, cero inventado. No merge main/Dot, no APK sin ok Angelo. Rollback = borrar rama.
