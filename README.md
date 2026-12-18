# Minimarket: Zombie Rush / Night District

**v0.55 · Godot 4.8 · Android arm64 · PRUEBA, no FINAL.** A playable mobile zombie shooter: explore interconnected districts, enter the minimarket for a rifle, survive waves and buy upgrades. Night District is part of the campaign, not a separate sample. Switch between an over-the-shoulder camera and a tilted top-down twin-stick view while playing. Mercer Square and Night District hold their nighttime lighting. Mercer Square’s marked travel gate leads to the optional Sunline Coast daylight chapter; return by the same gate to resume the night encounter. Sunline is an exploration route, not a full daylight horde campaign.

The District 1 minimarket wall now keeps zombie visuals on their correct side without closing its doorway. The Night District score popup follows the scored action and stays clear of the fixed HUD and touch controls. Night District retains varied horde approach lanes and a run-scoped weapon mastery display; mastery is tracking, not a damage buff. The native desktop gameplay proof and the unmeasured Android target are separate in [HANDOFF.md](HANDOFF.md).

## Run the game
1. Open **Godot 4.8 stable (standard, GDScript)**. Import the folder containing `project.godot`; let the project finish importing its assets.
2. Press **F5** for the title screen and select **PLAY**. No backend, credentials, paid services or editor plugins are required to run the project.
3. Mobile: touch the left side to move; use the right side to aim and the fire control to shoot. In top-down view, use both sticks. The in-game camera button changes the view; **START** opens pause, settings and test options where available. Pickups, shop and usable fixtures have contextual prompts.
4. Desktop: **WASD** move, right-mouse drag look, left click fire, **Q** cycle weapons, **G** grenade, **Esc** pause. Gamepad: left/right sticks move/aim, right trigger fire, **A** dash, **RB** cycle, **Back/View** camera, **Start** pause. The gameplay HUD and menus are in English.

## Build a test APK
- Install the matching **Godot 4.8 Android export templates**, JDK 17 and Android SDK/platform tools/build tools that match the editor. In Godot Editor Settings → Export → Android, set the Java and Android SDK paths and configure a **local** debug keystore. Never commit signing keys, passwords or `export_credentials.cfg`.
- In Project → Export, choose the existing **Android** preset. It uses arm64-v8a, Mobile renderer and landscape. This bootstrap aligns export metadata to versionCode 55/versionName 0.55; that is **not** a claim a v55 APK was previously built. The app ID is intentionally unchanged for compatible updates.
- From the project root (create the output folder first):
  ```sh
  mkdir -p exports
  godot --headless --editor --import --quit
  godot --headless --path . --export-debug Android exports/Minimarket_Zombie_Rush.apk
  ```
- Record the byte count (decimal MB = bytes / 1,000,000), SHA-256, signature verification, and install/launch result before distributing. Android updates require the original signer: a different key cannot update an existing install. Do not uninstall or erase game data as a workaround without the tester's consent.

## Project map
- `menu/`, `main.tscn`, `main.gd`: title, campaign entry and core game loop.
- `levels/`, `lighting/`, `wardrobe/`: scenes, district art, lighting and cosmetics.
- Root GDScript, shaders and HUD scripts: combat, cameras, animation and input. Much of the scenery is assembled procedurally in GDScript; separate models are not required.
- `audio/`: bundled recordings, generated effects and edits. Retain **RECORDED_AUDIO_CREDITS.txt**, **THIRD_PARTY_AUDIO.txt**, and **voices/SOURCES.txt**, including required attribution; not every bundled sound is CC0.
- `tests/`: smoke scenes, controls and rendering probes. See [HANDOFF.md](HANDOFF.md) for checks, status, evidence and branch assignments.

Private project; no permission to publish, sell, upload assets separately or grant third-party access is implied.
