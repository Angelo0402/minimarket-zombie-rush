extends SceneTree
## PRUEBA: lobby Ready (host + 2nd seat) -> loading gate -> prep enters
## the REAL match (main.tscn) automatically, look preset preserved,
## host peer still connected, red HUD present. Run:
## godot --headless --path . --fixed-fps 60 --script res://tests/lobby_ready_to_match_smoke.gd
const Presets := preload("res://coop/character_presets.gd")
var fails: Array[String] = []

func check(n: String, c: bool) -> void:
	print("READY2MATCH ", n, "=", c)
	if not c:
		fails.append(n)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var previous_look := Presets.load_look()
	set_meta("coop_from_menu", true)
	var lobby = (load("res://coop/coop_lobby.tscn") as PackedScene).instantiate()
	root.add_child(lobby)
	current_scene = lobby
	await process_frame
	await process_frame
	check("lobby_menu_role", lobby.role == "menu" and lobby.from_menu)
	# Wardrobe choice before hosting: hero_c outfit 4 (preset index 3).
	lobby.my_character = "hero_c"
	lobby.my_preset = 3
	lobby._start_host()
	check("host_seated", lobby.role == "host" and lobby.session.seats.size() == 1)
	check("host_peer_up", root.multiplayer.multiplayer_peer != null
		and root.multiplayer.is_server())
	# Second player seats + both Ready (host-validated session path).
	check("join_second", lobby.session.join(2, "hero_a", 0) == "")
	lobby.session.set_ready(2, true)
	lobby._toggle_ready() # host presses READY -> all ready -> loading
	check("all_ready_loading", lobby.session.phase == "loading"
		and lobby.session.start_reason == "all_ready")
	# Second player finishes loading; host gate loads staging + main.tscn,
	# marks loaded, prep begins and the scene must change by itself.
	lobby.session.mark_loaded(2)
	var deadline := Time.get_ticks_msec() + 30000
	while (current_scene == null or current_scene == lobby) \
			and Time.get_ticks_msec() < deadline:
		await process_frame
	check("entered_real_match", current_scene != null and current_scene != lobby
		and current_scene.scene_file_path == "res://main.tscn")
	if current_scene != null and current_scene != lobby:
		var g = current_scene
		await process_frame
		await process_frame
		check("district_real", int(g.district) == 1 and bool(g.wave_mode))
		check("look_preserved", String(g.player.get_meta("look_character", "")) == "hero_c"
			and int(g.player.get_meta("look_preset", -1)) == 3)
		check("host_still_host", root.multiplayer.multiplayer_peer != null
			and root.multiplayer.is_server()
			and root.multiplayer.get_unique_id() == 1)
		var meta: Dictionary = get_meta("coop_match", {})
		check("coop_match_meta", bool(meta.get("is_host", false))
			and String(meta.get("character", "")) == "hero_c"
			and int(meta.get("preset", -1)) == 3
			and (meta.get("seats", []) as Array).size() == 2)
		check("hud_present", is_instance_valid(g.mobile_combat_hud)
			and int(g.health) > 0)
		# Red health bar is drawn in mobile_combat_hud.gd (#ef344c).
		var hud_src := FileAccess.get_file_as_string("res://mobile_combat_hud.gd")
		check("hud_red_bar", hud_src.contains("#ef344c"))
		root.multiplayer.multiplayer_peer = null
	if previous_look.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Presets.LOOK_PATH))
	else:
		Presets.save_look(String(previous_look["character"]), int(previous_look["preset"]))
	print("READY2MATCH RESULT fails=", fails)
	quit(0 if fails.is_empty() else 1)
