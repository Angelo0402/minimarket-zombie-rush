# Angelo's December 18 interview | Current direction | PRUEBA

Decisions below supersede conflicting older handoff entries. This document is a design record, not proof of implementation or final approval.

## First candidate: camera and lighting
- Shoulder camera only, in solo and co-op. Remove all player-facing top-down choices and live camera switching. Keep existing saves compatible; an old top-down preference must open in shoulder view. Keep intro/dolly cinematic separate from the gameplay camera.
- Night throughout the playable map, including the gas station and market. Doors, inside/outside, checkpoints and reloads must not reset time of day. Interiors may use their own practical lights without changing the exterior night. Wet neon streets, reflections and readable navigation.
- The old camera-button position is reserved for the co-op microphone control. Don't show a fake working mic in solo or while voice is unavailable.

## Lobby, four characters and co-op
- Standalone 3D neon-street lobby with wet reflections and a low hero camera, no active gameplay behind it. Show four distinct characters (unique seats, identical stats, shared rig); five curated presets per character with different tops, sneakers and hair. Character faces have visible eyebrow, nose and mouth definition and lively idle behavior. Show a battle-ready expression on Ready. Swipe/drag to rotate in Wardrobe; choose appearance before Ready and keep it in-game and between chapters.
- Preserve distinct lobby countdown and in-world prep, prior 2–4 players / uniqueness / Ready rules. Muse owns session and loading on its branch; compare its isolated tests before attempting integration.
- Co-op voice is open-mic in the lobby and gameplay once the player explicitly enables it and Android grants microphone permission. Tap to mute; visible red X when muted. No recording/publishing, activation before permission, or new paid service without approval. End capture on leaving the party or app background. Keep unavailability explicit.

## Economy, progression and enemies
- Use paid doors (in-run currency only), not automatic unlock on a round. Prototype through 100 rounds with rising counts and enemy HP; don't raise enemy damage/speed yet. A headshot kill pays the same as a body kill. Keep last-hit payment and player wallets for co-op.
- Wall-mounted shop weapons. Perks include more health, faster reload and rapid fire. Original-name garage weapon upgrade changes damage and appearance (not branded as Pack-a-Punch). Keep two stores with the same stock and prior shopping cadence unless Angelo revises it.
- Mystery Box: pay in-run currency; lit reveal/spin lasting 4–5 seconds. Common white 45%, Uncommon green 30%, Rare blue 17%, Ultra purple 6.5%, Epic gold 1.5%. One original fictional Epic ray pistol; also sold at a very high in-run price. Distinct visual design by weapon, rarity-color muzzle flash, Rapid Fire attachment Rare+. Exact cost and balance remain tunable. Use `pistolas-rareza-prueba.png` and `pistolas-rareza-spec.md` as PRUEBA references only once found/verified, not proof of finished work.
- Award exactly two base grenades each round per player; extras purchasable. Preserve DASH button, 0.18s duration and 1.35s cooldown. Revive HUD is a fill circle with no numeric timer. Keep previously agreed revive rules.
- Rounds 5, 10 and 15 dog-only: map-wide fog + low alarm only (no title), dogs appear at distance and approach. Fog clears over five seconds; confirm the exact trigger in playtesting, without treating it as a change of hour. Last dog drops shared Max Ammo. From 16 dogs and zombies together. Preview seven original zombie silhouettes first; eventual ~20 rigged models. Blood decals fade slowly rather than disappearing abruptly. Quiet horror music, intensity ramps over rounds.

## Verification / merge
- First integrated candidate is shoulder-only + stable night; isolate the two changes so regressions can be identified. Separately test Mystery Box odds and lobby/roster; do not integrate new animations before Angelo sees the real movement GIF and approves. Maintain English game UI, one visual style and a 60 FPS Galaxy target; don't pause development waiting for device testing, measure on the final candidate.
- No merge without Angelo's approval; then QA, one APK. Mark all artifacts PRUEBA until approved. Record real GIF/screenshots, exact commit, what passed and what is still untested; device FPS cannot be inferred from desktop. No spending or publishing.
