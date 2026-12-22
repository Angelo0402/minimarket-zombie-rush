extends RefCounted
## Cosmetic state belongs only to the held weapon instance, not its shared mesh.
const FINISH := &"garage_original_finish"

static func sync(host:Node3D, owned:Dictionary)->void:
	for key:String in ["pistol", "rifle"]:
		var mount := host.get(key + "_mesh") as Node3D
		if not is_instance_valid(mount):
			continue
		var upgraded := bool(owned.get(key, false))
		# make_weapon builds the receiver, grip and forward cap in that order.
		# Keep the dark grip and any character/attachment nodes untouched.
		for i:int in [0, 2]:
			if i >= mount.get_child_count():
				continue
			var piece := mount.get_child(i) as MeshInstance3D
			if piece == null or piece.mesh == null:
				continue
			if upgraded and not piece.has_meta(FINISH):
				piece.set_meta(FINISH, [piece.material_override])
				var finish := StandardMaterial3D.new()
				var gold := (key == "pistol") == (i == 0)
				finish.albedo_color = Color("#dfab53") if gold else Color("#52c6d2")
				finish.metallic = 0.52
				finish.roughness = 0.34
				piece.material_override = finish
			elif not upgraded and piece.has_meta(FINISH):
				piece.material_override = piece.get_meta(FINISH)[0] as Material
				piece.remove_meta(FINISH)
