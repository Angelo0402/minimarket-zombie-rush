extends RefCounted
## Original Night District wardrobe details. The imported skin drives the body;
## this single opaque, shadowless surface rides the existing chest bone.
static var _meshes: Dictionary = {}
static var _cloth: StandardMaterial3D

static func apply(src: Node, slot: int, runner: bool) -> void:
	var sk := src as Skeleton3D
	if sk == null:
		var rigs := src.find_children("*", "Skeleton3D", true, false)
		if rigs.is_empty(): return
		sk = rigs[0] as Skeleton3D
	if sk == null or sk.has_node("DistrictWardrobe"): return
	var idx := sk.find_bone("Torso")
	var ni := sk.find_bone("Neck")
	var li := sk.find_bone("UpperArm.L")
	var ri := sk.find_bone("UpperArm.R")
	if mini(mini(idx, ni), mini(li, ri)) < 0: return
	var rest := sk.get_bone_global_rest(idx)
	var up := sk.get_bone_global_rest(ni).origin - rest.origin
	var across := sk.get_bone_global_rest(li).origin - sk.get_bone_global_rest(ri).origin
	var w := across.length() * 0.5
	var h := up.length()
	if minf(w,h) < 0.00001: return
	var x := across.normalized()
	var z := x.cross(up.normalized()).normalized()
	var y := z.cross(x)
	var form := Transform3D(Basis(x*w, y*h, z*w), rest.origin)
	var style := posmod(slot + int(runner), 3)
	if not _meshes.has(style): _meshes[style] = _make(style)
	var hook := BoneAttachment3D.new()
	hook.name = "DistrictWardrobe"
	hook.set_meta(&"zombie_detail", true)
	sk.add_child(hook)
	hook.bone_name = sk.get_bone_name(idx)
	var layer := MeshInstance3D.new()
	layer.name = ["MarketApron", "UtilityVest", "CourierWrap"][style]
	layer.set_meta(&"zombie_detail", true)
	layer.mesh = _meshes[style]
	layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hook.add_child(layer)
	layer.transform = rest.affine_inverse() * form

static func _p(a: float, y: float, lift: float) -> Vector3:
	var waist := clampf((y + 0.85) / 1.3,0.0,1.0)
	return Vector3(sin(a)*(0.80+0.17*waist+lift),y,cos(a)*(0.54+0.12*waist+lift))

static func _band(st: SurfaceTool, a: float, b: float, lo: float, hi: float, tint: Color, slant: float = 0.0, rag: float = 0.0, lift: float = 0.0) -> void:
	var n := maxi(2,ceili(absf(b-a)*3.2))
	for i in n:
		var t0 := float(i)/n
		var t1 := float(i+1)/n
		var l := lerpf(a,b,t0)
		var r := lerpf(a,b,t1)
		var q := [_p(l,lo+slant*t0-rag*float(i%2),lift), _p(r,lo+slant*t1-rag*float((i+1)%2),lift), _p(r,hi+slant*t1,lift), _p(l,hi+slant*t0,lift)]
		for k in [0,2,1,0,3,2]:
			st.set_color(tint)
			st.add_vertex(q[k])

static func _make(style: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match style:
		0: # Split market apron: cloth bib, torn skirt, cross-back ties, clipped blank badge.
			_band(st,-0.83,0.83,-0.73,0.38,Color("#41696a"),0.0,0.14)
			_band(st,-PI,PI,-0.33,-0.19,Color("#634c3e"),0,0,0.035)
			_band(st,1.42,4.55,-0.14,0.03,Color("#426563"),0.58)
			_band(st,-0.52,-0.18,0.15,0.28,Color("#b8a783"),0,0,0.05)
		1: # Open maintenance jerkin: split front, reflective stripe and pocket flaps.
			_band(st,0.14,TAU-0.14,-0.37,0.57,Color("#8c552f"),0,0.14)
			_band(st,0.18,TAU-0.18,0.15,0.24,Color("#c7b883"),0,0,0.035)
			for a: float in [-0.89,0.34]:
				_band(st,a,a+0.54,-0.27,0.03,Color("#574d42"),0,0,0.055)
				_band(st,a,a+0.54,-0.05,0.05,Color("#776857"),0,0,0.07)
		2: # Torn asymmetrical shawl wraps one shoulder; a contrasting strap secures it.
			_band(st,-2.65,1.38,-0.24,0.22,Color("#675578"),0.41,0.13)
			_band(st,1.38,TAU-2.65,0.17,0.63,Color("#675578"),-0.41,0.10)
			_band(st,-1.00,1.26,-0.57,-0.44,Color("#9a7d59"),0.97,0,0.05)
			_band(st,-0.80,-0.40,-0.59,-0.34,Color("#51403b"),0,0,0.085)
	if _cloth == null:
		_cloth = StandardMaterial3D.new()
		_cloth.vertex_color_use_as_albedo = true
		_cloth.vertex_color_is_srgb = true
		_cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
		_cloth.roughness = 0.93
	st.generate_normals()
	st.set_material(_cloth)
	return st.commit()
