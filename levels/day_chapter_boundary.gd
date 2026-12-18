extends RefCounted
## Non-blocking chapter-wayfinding. No process, physics, interaction or input:
## chapter selection and the travel button belong to the host scene.

static func hint(is_day: bool) -> String:
	return "Return to Mercer Square  •  Night chapter" if is_day else "Travel to Sunline Coast  •  Day chapter"

static func build(parent: Node3D, is_day: bool, at: Vector3) -> void:
	# Keep this on the SIDE of the gate. The sign fits within a 1.8 m width.
	var key := "MercerReturnWayfinder" if is_day else "SunlineDepartureWayfinder"
	if parent.get_node_or_null(NodePath(key)) != null:
		return
	var sign := Node3D.new()
	sign.name = key
	parent.add_child(sign)
	sign.position = at
	sign.rotation.y = 0.0 if is_day else PI
	var dark := _surface(Color("#14232d"), false)
	var metal := _surface(Color("#626b6b"), false)
	var accent := Color("#a3d7fc") if is_day else Color("#ffc969")
	var stripe := _surface(accent, true)
	_box(sign, Vector3(0,0.95,0), Vector3(0.11,1.90,0.11), metal)
	_box(sign, Vector3(0,1.67,0), Vector3(1.82,0.90,0.11), dark)
	_box(sign, Vector3(0,2.06,0), Vector3(1.80,0.065,0.12), stripe)
	# Label the reverse face too; mirrored text is never shown.
	for face in [1,-1]:
		var f := Node3D.new()
		sign.add_child(f)
		if face < 0:
			f.rotation.y = PI
		_label(f, "NIGHT CHAPTER" if is_day else "DAY CHAPTER", 1.83, 0.0044, accent)
		_label(f, "MERCER SQUARE" if is_day else "SUNLINE COAST", 1.55, 0.0055, Color("#fff9ed"))

	_build_shutter(sign, parent.to_global(Vector3(0, at.y, 61.30 if is_day else 63.17)), is_day, accent)

static func _build_shutter(sign: Node3D, world_at: Vector3, is_day: bool, accent: Color) -> void:
	var bay := Node3D.new()
	bay.name = "TransitShutter"
	sign.add_child(bay)
	bay.global_position = world_at
	var rail := _surface(Color("#1c3036"), true)
	var panel := _surface(Color("#22383d"), true)
	var ribs := _surface(Color("#30484b"), true)
	var seal := _surface(Color("#101b24"), true)
	var light := _surface(accent.darkened(0.26), true)
	_box(bay,Vector3(0,2.07,0),Vector3(5.76,4.15,0.11),seal)
	_box(bay,Vector3(0,1.87,0.061),Vector3(5.50,3.65,0.065),panel)
	for x in [-2.77,2.77]:
		_box(bay,Vector3(x,1.85,0.10),Vector3(0.18,3.7,0.17),rail)
		_box(bay,Vector3(x,2.41,0.196),Vector3(0.045,0.52,0.021),light)
	_box(bay,Vector3(0,0.12,0.11),Vector3(5.48,0.19,0.10),rail)
	_box(bay,Vector3(0,3.93,0.105),Vector3(5.62,0.44,0.15),rail)
	_box(bay,Vector3(0,4.10,0.195),Vector3(5.32,0.024,0.02),light)

	var slats := MultiMesh.new()
	slats.transform_format = MultiMesh.TRANSFORM_3D
	var slat_mesh := BoxMesh.new()
	slat_mesh.size = Vector3(5.34,0.026,0.026)
	slats.mesh = slat_mesh
	slats.instance_count = 19
	for row in range(slats.instance_count):
		slats.set_instance_transform(row, Transform3D(Basis.IDENTITY,Vector3(0,0.25+0.18*row,0.104)))
	var row_mesh := MultiMeshInstance3D.new()
	row_mesh.multimesh = slats
	row_mesh.material_override = ribs
	row_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bay.add_child(row_mesh)

	var badge := Node3D.new()
	badge.position = Vector3(0,0,0.130)
	bay.add_child(badge)
	_label(badge, "MERCER TRANSIT   /   NIGHT SERVICE" if is_day else "SUNLINE TRANSIT   /   DAY SERVICE", 3.92, 0.0041, accent)
	_box(bay,Vector3(0,1.78,0.125),Vector3(1.44,0.35,0.035),rail)
	_label(badge,"TRAVEL GATE",1.78,0.0038,Color("#e4ddcf"))

static func _surface(tint: Color, unlit: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.roughness = 0.88
	if unlit:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

static func _box(p: Node3D, at: Vector3, size: Vector3, mat: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(node)
	node.position = at

static func _label(p: Node3D, line: String, y: float, pixels: float, tint: Color) -> void:
	var n := Label3D.new()
	n.text = line
	n.font_size = 34
	n.pixel_size = pixels
	n.modulate = tint
	n.outline_size = 2
	n.outline_modulate = Color("#10151a")
	n.double_sided = false
	n.shaded = false
	p.add_child(n)
	n.position = Vector3(0,y,0.063)
