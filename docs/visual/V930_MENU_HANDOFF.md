# V930 integration: title and settings
Base: Muse v930, 3fea951bd3f9ad2b2ac7de16cc3fd6f727d92f35. Leave main and Muse's branch unchanged.

The cover now has real visible PLAY / MULTIPLAYER / SETTINGS buttons in that order. The original solo, multiplayer and Feedback handlers were retained. Settings groups the existing preferences under Controls and Audio, and adds a saved 100% / 75% 3D resolution choice under Graphics; only the viewport's 3D scale changes, not the HUD scale. The same widget is used from pause. Menu music remains the existing title music control.

QA: Godot 4.8, real title scene, persisted values verified on a new process, original solo D1 HUD and multiplayer lobby entry. See tests/v930_settings_categories_smoke.gd (run first with -- --write, then without, using the same isolated user data directory). No rendered, hardware FPS, matchmaking, or two-phone verification. Next: verify physical layout, then polish the lobby without replacing it. No APK and no merge into main.
