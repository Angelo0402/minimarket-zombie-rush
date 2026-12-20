extends SceneTree
## Bloque5 Arte: no top-down/CAMERA, MIC in its slot, red bar no hearts.
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var flags:Dictionary={}
	var cfg:=ConfigFile.new()
	cfg.set_value("controls","top_down",true)
	var Settings=load("res://menu/control_settings.gd")
	flags["legacy_pref_ignored"]=Settings.read_top_down(cfg)==false
	var g:Node=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	await process_frame
	g.set_camera_mode(true)
	flags["shoulder_forced"]=g.top_down==false
	var p=g.pause_panel
	flags["mic_slot"]=p.mic_button.text=="MIC" and p.mic_button.get_global_rect().position.x>root.size.x-200
	p.toggle_mic()
	flags["mic_mutes"]=p.mic_muted and p.mic_button.text=="MUTED"
	p.toggle_mic()
	flags["mic_unmutes"]=not p.mic_muted and p.mic_button.text=="MIC"
	flags["no_heart_mobile"]=not g.mobile_combat_hud.icons.has("heart")
	var night=load("res://night_district_hud.gd").new()
	night._load_icons()
	flags["no_heart_night"]=not night.icons.has("heart")
	flags["red_bar"]=night.health_fill_color(100)==Color("#ef344c")
	var texts:Array[String]=[]
	var stack:Array=[p.settings_panel]
	while not stack.is_empty():
		var n:Node=stack.pop_back()
		if n is Button or n is Label:
			texts.append(n.text)
		stack.append_array(n.get_children())
	flags["settings_no_topdown"]=not texts.has("Top-Down") and not texts.has("Camera view")
	print("ARTE B5 ",flags)
	quit(0 if not flags.values().has(false) else 1)
