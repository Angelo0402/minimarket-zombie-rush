extends RefCounted

# Visual models only. Gameplay IDs, titles, prices and stats live in
# arsenal_weapons.gd / main.gd and are NOT changed by this file.
# Pack models: Weapons Pack Lowpoly Pro by 00amza, CC BY 4.0
# (see res://art/weapons/CREDITS.md). Fictional file names, grip pivot,
# muzzle toward -X in the GLB; rotation.y=-PI/2 puts the muzzle at -Z,
# the game's forward. ray_pistol / echo_resonator have no pack equivalent
# and keep their original procedural silhouettes.
const EchoArt := preload("res://levels/echo_resonator_visual.gd")
const PrismArt := preload("res://levels/prism_pistol_visual.gd")
const PACK_SCENES := {
	"pistol": preload("res://art/weapons/night_pistol.glb"),
	"rifle": preload("res://art/weapons/patrol_rifle.glb"),
	"smg": preload("res://art/weapons/compact_smg.glb"),
	"burst_rifle": preload("res://art/weapons/pulse_rifle.glb"),
	"heavy_rifle": preload("res://art/weapons/heavy_carbine.glb"),
	"sniper": preload("res://art/weapons/longshot_rifle.glb"),
}
# Hand scale per weapon (real-world metres -> readable third-person size).
const PACK_SCALE := {
	"pistol": 1.55,
	"rifle": 1.14,
	"smg": 1.70,
	"burst_rifle": 1.19,
	"heavy_rifle": 1.12,
	"sniper": 1.04,
}
# Muzzle tip relative to the mount the model is built into.
const TIPS := {
	"echo_resonator": EchoArt.TIP,
	"ray_pistol": PrismArt.TIP,
	"pistol": Vector3(0, 0.02, -0.29),
	"rifle": Vector3(0, 0.02, -0.69),
	"sniper": Vector3(0, 0.02, -1.00),
	"smg": Vector3(0, 0.02, -0.43),
	"burst_rifle": Vector3(0, 0.02, -0.65),
	"heavy_rifle": Vector3(0, 0.02, -0.75),
}

static func muzzle_tip(kind: String) -> Vector3:
	return TIPS.get(kind, Vector3(0, 0.02, -0.67))

static func is_pack(kind: String) -> bool:
	return PACK_SCENES.has(kind)

static func build(_g: Node3D, mount: Node3D, kind: String) -> void:
	match kind:
		"echo_resonator":
			EchoArt.build(_g, mount)
		"ray_pistol":
			PrismArt.build(_g, mount)
		_:
			if PACK_SCENES.has(kind):
				_build_pack(mount, kind)

static func _build_pack(mount: Node3D, kind: String) -> Node3D:
	var model: Node3D = (PACK_SCENES[kind] as PackedScene).instantiate()
	model.name = "PackWeapon_" + kind
	model.rotation.y = -PI / 2.0
	model.scale = Vector3.ONE * float(PACK_SCALE[kind])
	mount.add_child(model)
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		# Held / wall / mystery display: no shadow cost, no shadow acne.
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Pack textures are dark (night scene): lift albedo on a per-instance
		# duplicate so the shared GLB material is never mutated.
		var source := piece.get_active_material(0)
		if source is StandardMaterial3D:
			var lifted := (source as StandardMaterial3D).duplicate() as StandardMaterial3D
			lifted.albedo_color = Color(1.35, 1.35, 1.38)
			piece.material_override = lifted
	return model
