extends SceneTree
## Weapons pack PRUEBA smoke: six approved GLB visuals in hand, tips,
## real fire consumes ammo, credits file present. IDs/stats untouched.
const ArsenalModels := preload("res://levels/arsenal_models.gd")
const KEYS: Array[String] = ["pistol", "rifle", "smg", "burst_rifle", "heavy_rifle", "sniper"]

func _initialize() -> void:
	call_deferred("run")

func has_pack(mount: Node) -> bool:
	if mount == null:
		return false
	for node in mount.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh != null and mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			return true
	return false

func run() -> void:
	var results: Dictionary = {}
	results["credits"] = FileAccess.file_exists("res://art/weapons/CREDITS.md")
	var g: Node = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	current_scene = g
	await process_frame
	await process_frame
	results["pistol_pack"] = has_pack(g.pistol_mesh)
	results["rifle_pack"] = has_pack(g.rifle_mesh)
	var specials := true
	for kind in ["smg", "burst_rifle", "heavy_rifle", "sniper"]:
		specials = specials and g.special_meshes.has(kind) and has_pack(g.special_meshes[kind])
	results["special_pack"] = specials
	var tips := true
	for kind in KEYS:
		tips = tips and ArsenalModels.muzzle_tip(kind).z < -0.2
	results["tips_forward"] = tips
	# Real fire: pistol ammo drops by one.
	g.equip(false)
	g.fire_cd = 0.0
	var before: int = g.pistol_ammo
	g.fire()
	results["pistol_fire"] = g.pistol_ammo == before - 1
	# Rifle visual equips and fires.
	g.rifle_ammo = 10
	g.equip(true)
	g.fire_cd = 0.0
	g.fire()
	results["rifle_fire"] = g.rifle_ammo == 9 and g.rifle_mesh.visible
	var ok := true
	for k in results:
		ok = ok and bool(results[k])
		print("WEAPONS_PACK ", k, "=", results[k])
	print("WEAPONS_PACK RESULT ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
