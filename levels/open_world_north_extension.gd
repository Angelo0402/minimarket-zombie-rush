extends RefCounted

# One geometry specification feeds the renderer and the district's collision registry.
static func solids() -> Array[AABB]:
	var result: Array[AABB] = []
	for z in [115.5, 124.5, 133.5, 142.5, 151.5, 160.5]:
		result.append(AABB(Vector3(-16, 0, z - 3.5), Vector3(7.5, 5.4, 7)))
	for z in [112.0, 121.0, 144.0, 153.0]:
		result.append(AABB(Vector3(8.4, 0, z), Vector3(7.5, 5, 8)))
	# Courtyard street wall has a five-metre opening; interior stays walkable.
	for zrange in [Vector2(129, 132.5), Vector2(137.5, 144)]:
		result.append(AABB(Vector3(8.4, 0, zrange.x), Vector3(0.25, 2, zrange.y-zrange.x)))
	for span in [Vector2(129,132.5),Vector2(137.5,144)]:
		result.append(AABB(Vector3(15.75,0,span.x),Vector3(.25,3.4,span.y-span.x)))
	# Keep the old terminal barrier on either shoulder; its center is the new road.
	for x:float in [-16.,4.8]:
		result.append(AABB(Vector3(x,0,164.1),Vector3(11.2,1.4,.35)))
	for x in [-5.95,5.95]:
		for z in [118,130,142,154]:
			result.append(AABB(Vector3(x-0.09,0,z-0.09),Vector3(0.18,3.3,0.18)))
	result.append(AABB(Vector3(-16,0,112),Vector3(.1,1.15,52.1)))
	for span in [Vector2(112,132.5),Vector2(137.5,164.1)]:
		result.append(AABB(Vector3(15.9,0,span.x),Vector3(.1,1.15,span.y-span.x)))
	return result

static func _box(groups: Dictionary, key: String, center: Vector3, size: Vector3) -> void:
	if not groups.has(key):
		groups[key] = []
	groups[key].append(Transform3D(Basis.from_scale(size), center))

static func build(_g, root: Node3D) -> void:
	var groups := {}
	var palette := {"road":"222938","walk":"505466","mark":"a7adb2","wet":"314452","wall":"555668","brick":"66505a","metal":"343947","cyan":"3c9baf","gold":"bb8353","glass":"324956","night":"252b39"}
	_box(groups,"road",Vector3(0,-0.075,138.1),Vector3(32,0.15,52.2))
	for x in [-6.8,6.8]:
		_box(groups,"walk",Vector3(x,0.008,138.1),Vector3(3.2,0.016,52.2))
	for i in range(13):
		var z := 114.0 + i*4
		_box(groups,"mark",Vector3(0,0.012,z),Vector3(0.12,0.014,1.8))
		_box(groups,"wet",Vector3(-3.3 + (i%3)*2.2,0.005,z+0.6),Vector3(0.65+(i%4)*0.27,0.008,1.8))
	for z in [117,146]:
		for i in range(9):
			_box(groups,"mark",Vector3(-4.4+i*1.1,0.017,z),Vector3(0.58,0.015,2.2))
	var pieces := solids()
	for i in range(pieces.size()):
		var block := pieces[i]
		_box(groups,"metal" if i >= 14 else ["brick","wall","metal"][i%3],block.get_center(),block.size)
		if i >= 10:
			continue
		var side := -1 if i < 6 else 1
		var x := block.end.x if side < 0 else block.position.x
		var z := block.get_center().z
		var accent := "cyan" if i%3 else "gold"
		_box(groups,accent,Vector3(x-side*0.035,2.95,z),Vector3(0.07,0.12,5.9))
		for j in range(3):
			_box(groups,"glass",Vector3(x-side*0.018,1.52,z-2.1+j*2.1),Vector3(0.036,2.38,1.82))
		# Towers and their window bands sit outside the playable bounds.
		var skyline_x := 39.0 if side>0 and absf(z-136.5)<12 else 20.5
		var h := 8.0+(i*7%11)
		_box(groups,"night",Vector3(side*skyline_x,h*0.5,z),Vector3(6,h,6.8))
		for j in range(3):
			_box(groups,accent,Vector3(side*(skyline_x-3.03),h-1.5-j*1.7,z+0.5),Vector3(0.045,0.13,3.2))
	for x in [-5.95,5.95]:
		for z in [118,130,142,154]:
			var tip := signf(x)*4.35
			_box(groups,"metal",Vector3((x+tip)*0.5,3.32,z),Vector3(absf(x-tip)+0.18,0.13,0.21))
			_box(groups,"cyan" if x < 0 else "gold",Vector3(tip,3.22,z),Vector3(0.48,0.09,0.32))
	var water := MeshInstance3D.new()
	water.name = "NorthExtension_WetSheen"
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(10.5,52)
	var sheen := ShaderMaterial.new()
	sheen.shader = preload("res://lighting/north_street_wet.gdshader")
	sheet.material = sheen
	water.mesh = sheet
	water.position = Vector3(0,0.026,138)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(water)
	for key in groups:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color.from_string(palette[key],Color.GRAY)
		mat.roughness = 0.23 if key in ["wet","glass"] else 0.82
		if key in ["cyan","gold"]:
			mat.emission_enabled = true
			mat.emission = mat.albedo_color
			mat.emission_energy_multiplier = 0.65
		var cube := BoxMesh.new()
		cube.material = mat
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = cube
		batch.instance_count = groups[key].size()
		for i in range(batch.instance_count):
			batch.set_instance_transform(i, groups[key][i])
		var visual := MultiMeshInstance3D.new()
		visual.name = "NorthExtension_" + str(key)
		visual.multimesh = batch
		visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(visual)
