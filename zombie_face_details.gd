extends RefCounted
## Original small facial forms, authored in the measured Head bone space.
## The source rig scales these coordinates by 100 before the fitted game scale.
static var _faces: Dictionary = {}
static var _palette: StandardMaterial3D

static func install(rig: Skeleton3D, variant: StringName) -> bool:
	var index := rig.find_bone("Head")
	if index < 0:
		return false
	if rig.has_node("ZombieFaceDetails"):
		return true
	var mount := BoneAttachment3D.new()
	mount.name = "ZombieFaceDetails"
	mount.bone_idx = index
	rig.add_child(mount)
	var female := variant == &"female"
	var center := Vector3(0.0,0.0047,0.0048)
	var pieces := [
		["Jaw", Vector3(0.00013,0.00348,0.00368),(Vector3(0.00218,0.00071,0.00078) if female else Vector3(0.00242,0.00081,0.00084)),Color("#786b50") if female else Color("#829164"),-0.13],
		["Mouth", Vector3(0.00019,0.00376,0.00457),(Vector3(0.00139,0.00041,0.00025) if female else Vector3(0.00163,0.00055,0.00025)),Color("#29151a"),-0.15],
		["BrokenTooth", Vector3(-0.00029,0.00392,0.00473),Vector3(0.00025,0.00017,0.00013),Color("#b7a987"),0.16],
		["MouthStain", Vector3(0.00102,0.00370,0.00450),Vector3(0.00044,0.00020,0.00036),Color("#5e2e31"),-0.31],
		["NoseBridge", Vector3(0.00007,0.00479,0.00483),(Vector3(0.00052,0.00063,0.00033) if female else Vector3(0.00061,0.00076,0.00034)),Color("#a28e68") if female else Color("#9da47b"),0.15],
		["EyeSocketL", center+Vector3(-0.00143,0.00068,0.00008),Vector3(0.00083,0.00050,0.00029),Color("#262322"),-0.20],
		["EyeSocketR", center+Vector3(0.00144,0.00052,0.00008),Vector3(0.00091,0.00038,0.00029),Color("#302724"),0.23],
		["EyeL", center+Vector3(-0.00139,0.00069,0.00033),Vector3(0.00037,0.00025,0.00016),Color("#d6c79c") if female else Color("#dddb9a"),-0.20],
		["EyeR", center+Vector3(0.00140,0.00054,0.00033),Vector3(0.00024,0.00016,0.00017),Color("#b3a57b") if female else Color("#aa925a"),0.23],
		["Scar", center+Vector3(-0.00225 if female else 0.00223,0.00003,0.00003),Vector3(0.00015,0.00055,0.00013),Color("#753b42"),-0.37 if female else 0.45]
	]
	# Thin independent contrast planes above the existing skin. Do not
	# obscure the eye or nose features or alter any part of the shared GLB.
	pieces.append(["CheekCreaseL",Vector3(-.00185,.00453,.00486),Vector3(.00060,.00018,.00010),Color("#5f5347") if female else Color("#656849"),-.37])
	pieces.append(["CheekCreaseR",Vector3(.00176,.00447,.00480),Vector3(.00056,.00014,.00012),Color("#6f5d50") if female else Color("#748059"),.30])
	pieces.append(["UnevenBrow",Vector3(-.00155,.00576,.00483),Vector3(.00076,.00013,.00012),Color("#565346") if female else Color("#4f5b40"),-.19])
	for piece in pieces:
		var marker := Marker3D.new()
		marker.name = piece[0]
		marker.position = piece[1]
		mount.add_child(marker)
	if not _faces.has(variant):
		_faces[variant] = _build(pieces)
	var face := MeshInstance3D.new()
	face.name = "FaceSurface"
	face.mesh = _faces[variant]
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mount.add_child(face)
	return true

static func _build(pieces: Array) -> ArrayMesh:
	if _palette == null:
		_palette = StandardMaterial3D.new()
		_palette.vertex_color_use_as_albedo = true
		_palette.roughness = 0.85
		_palette.cull_mode = BaseMaterial3D.CULL_DISABLED
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for piece in pieces:
		var origin: Vector3 = piece[1]
		var half: Vector3 = piece[2]
		var tone: Color = piece[3]
		var tilt: float = piece[4]
		var basis := Basis(Vector3.BACK,tilt)
		for ring in range(4):
			for radial in range(8):
				var a := _point(ring,radial)
				var b := _point(ring+1,radial)
				var c := _point(ring+1,radial+1)
				var d := _point(ring,radial+1)
				if ring > 0:
					_emit(st,a,d,c,origin,half,basis,tone)
				if ring < 3:
					_emit(st,a,c,b,origin,half,basis,tone)
	st.set_material(_palette)
	return st.commit()

static func _point(ring: int, radial: int) -> Vector3:
	var p := PI*float(ring)/4.0
	var t := TAU*float(radial)/8.0
	return Vector3(sin(p)*cos(t),cos(p),sin(p)*sin(t))

static func _emit(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, origin: Vector3, half: Vector3, basis: Basis, tone: Color) -> void:
	var u := basis*(a*half)
	var v := basis*(b*half)
	var w := basis*(c*half)
	var normal := (v-u).cross(w-u).normalized()
	if normal.dot(u+v+w)<0.0:
		normal = -normal
	for point in [u,v,w]:
		st.set_normal(normal)
		st.set_color(tone)
		st.add_vertex(origin+point)


static var _native:Dictionary={}

## Same cached cosmetic treatment for original native variants. Coordinates
## here are already in native meter-scale joint space, not the imported rig.
static func install_native(head:Node3D,spine:Node3D,style:String)->void:
	if head.has_node("NativeZombieCheekPlanes"):
		return
	if not _native.has(style):
		var tint:=Color("#6b5048") if style=="civilian" else Color("#697742") if style=="runner" else Color("#626543") if style=="brute" else Color("#747451")
		var shadow:=tint.darkened(.33)
		var collar:=Color("#577c73") if style=="civilian" else Color("#786184") if style=="runner" else Color("#b68758") if style=="brute" else Color("#a89575")
		var face:=_build([
			["L",Vector3(-.194,.106,.303),Vector3(.083,.024,.026),shadow,-.34],
			["R",Vector3(.193,.086,.306),Vector3(.073,.018,.022),tint,.31],
			["Brow",Vector3(-.142,.245,.321),Vector3(.102,.019,.022),shadow,-.17],
			["Fold",Vector3(.082,.079,.318),Vector3(.019,.040,.018),shadow,-.21]
		])
		var cloth:=_build([
			["CollarL",Vector3(-.126,1.123,.208),Vector3(.115,.051,.034),collar,-.36],
			["CollarR",Vector3(.093,1.095,.216),Vector3(.108,.045,.033),collar.darkened(.23),.32],
			["Thread",Vector3(-.039,1.038,.233),Vector3(.008,.044,.009),collar.lightened(.22),-.41],
			["Thread2",Vector3(.176,1.057,.228),Vector3(.023,.006,.008),collar.lightened(.25),.61]
		])
		_native[style]=[face,cloth]
	_mount_layer(head,"NativeZombieCheekPlanes",_native[style][0])
	_mount_layer(spine,"NativeZombieFoldedCollar",_native[style][1])

static func _mount_layer(parent:Node3D,label:String,mesh:ArrayMesh)->void:
	var n:=MeshInstance3D.new()
	n.name=label
	n.mesh=mesh
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
