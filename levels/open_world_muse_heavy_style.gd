extends RefCounted
## Original battered lamellar apron for the industrial heavy. All new geometry
## rides the chest; only this MeshInstance gets material overrides.
static var _metal: StandardMaterial3D
static var _plates: Dictionary = {}
static var _finishes: Dictionary = {}

static func apply(_src: Node3D, rig: Skeleton3D, mesh: MeshInstance3D, slot: int) -> bool:
	if rig.has_node("HeavyChestHarness"): return true
	var ci := rig.find_bone("chest")
	var ni := rig.find_bone("neck")
	var li := rig.find_bone("upper_arm_L")
	var ri := rig.find_bone("upper_arm_R")
	var ji := rig.find_bone("jaw")
	if mini(mini(ci,ni),mini(mini(li,ri),ji)) < 0: return false
	var rest := rig.get_bone_global_rest(ci)
	var top := rig.get_bone_global_rest(ni).origin - rest.origin
	var across := rig.get_bone_global_rest(li).origin - rig.get_bone_global_rest(ri).origin
	var x := across.normalized()
	var up := top.normalized()
	var front := x.cross(up).normalized()
	if front.dot(rig.get_bone_global_rest(ji).origin-rest.origin) < 0: front = -front
	var broad := across.length() > 0.57
	var variant := posmod(slot,2)
	for i in mesh.mesh.get_surface_count():
		var source := mesh.mesh.surface_get_material(i) as StandardMaterial3D
		if not source: continue
		var key := String(source.resource_name).to_lower()
		var tone := Color.TRANSPARENT
		if key.ends_with("_vest") or key.ends_with("_apron"): tone = Color("#554639") if variant else Color("#34485a")
		elif key.ends_with("_shirt") or key.ends_with("_sweater"): tone = Color("#293439")
		elif key.ends_with("_pack") or key.ends_with("_cap"): tone = Color("#755143")
		elif key.ends_with("_scarf") or key.ends_with("_paper") or key.ends_with("_ice"): tone = Color("#bf9460")
		elif key.ends_with("_skin"): tone = Color("#aca27d")
		elif key.ends_with("_skin_dark"): tone = Color("#6b695a")
		if tone.a == 0: continue
		var mk := "%d/%s" % [source.get_instance_id(),tone.to_html()]
		if not _finishes.has(mk):
			var finish := source.duplicate() as StandardMaterial3D
			finish.albedo_color = tone
			if key.ends_with("_skin"):
				finish.emission_enabled = true
				finish.emission = tone
				finish.emission_energy_multiplier = .055
			_finishes[mk] = finish
		mesh.set_surface_override_material(i,_finishes[mk])
	var hook := BoneAttachment3D.new()
	hook.name = "HeavyChestHarness"
	rig.add_child(hook)
	hook.bone_name = &"chest"
	var key := int(broad)*2 + variant
	if not _plates.has(key): _plates[key] = _make(broad,variant)
	var shell := MeshInstance3D.new()
	shell.name = "SalvagedPlateYoke"
	shell.mesh = _plates[key]
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hook.add_child(shell)
	shell.transform = rest.affine_inverse()*Transform3D(Basis(x*across.length()*0.5,up*top.length(),front),rest.origin)
	return true

static func _tri(st: SurfaceTool, a: Vector3,b: Vector3,c: Vector3,tint: Color) -> void:
	for p: Vector3 in [a,b,c]:
		st.set_color(tint)
		st.add_vertex(p)

static func _make(broad: bool, variant: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var depth := .255 if broad else .211
	var coat := Color("#8c6849") if variant else Color("#586e77")
	var edge := Color("#b99664")
	# Folded shoulders wrap the lateral contours back into the original vest.
	for side: float in [-1.,1.]:
		var inner := Vector3(.22*side,.98,depth*.96)
		var crest := Vector3(.76*side,1.32,depth*.62)
		var outer := Vector3(1.13*side,1.03,.045)
		var corner := Vector3(1.05*side,.57,depth*.66)
		var base := Vector3(.55*side,.42,depth*1.04)
		_tri(st,inner,crest,base,coat.lightened(.09))
		_tri(st,crest,corner,base,coat)
		_tri(st,crest,outer,corner,edge.darkened(.22))
		_tri(st,outer,crest,Vector3(.82*side,1.16,-.06),coat.darkened(.15))
		# Two separate folded ribs surrounding the existing central fastening.
		for row in 2:
			var y := .28 - row*.63
			var a := Vector3(.13*side,y,depth*1.08)
			var b := Vector3(.87*side,y+.19,depth*.89)
			var c := Vector3(.84*side,y-.17,depth*.93)
			var d := Vector3(.18*side,y-.39,depth*1.09)
			_tri(st,a,b,c,coat)
			_tri(st,a,c,d,coat.darkened(.08))
			_tri(st,d,c,d-Vector3(0,.09,.008),edge)
	if _metal == null:
		_metal = StandardMaterial3D.new()
		_metal.vertex_color_use_as_albedo = true
		_metal.vertex_color_is_srgb = true
		_metal.cull_mode = BaseMaterial3D.CULL_DISABLED
		_metal.roughness = .83
		_metal.metallic = .16
	st.generate_normals()
	st.set_material(_metal)
	return st.commit()
