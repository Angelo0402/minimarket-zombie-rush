extends RefCounted
## Visibility-range LOD helpers for the Night District open world.
## Distances are metres from the active camera. Fade margins overlap neighbouring levels.

const LOD0_END:=24.0
const LOD1_BEGIN:=20.0
const LOD1_END:=52.0
const LOD2_BEGIN:=46.0
const LOD2_END:=100.0
const LOD3_BEGIN:=90.0
const LOD3_END:=180.0
const HLOD_BEGIN:=100.0
const HLOD_END:=420.0
const FADE0:=5.0
const FADE1:=6.0
const FADE2:=8.0
const FADE3:=12.0
const FADE_HLOD:=20.0

static func apply_range(node:Node, begin:float, end:float, margin:float)->void:
	if node is GeometryInstance3D:
		var geo:=node as GeometryInstance3D
		geo.visibility_range_begin=begin
		geo.visibility_range_end=end
		geo.visibility_range_begin_margin=margin
		geo.visibility_range_end_margin=margin
		geo.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		geo.lod_bias=0.85
		geo.extra_cull_margin=2.0
	for child in node.get_children():
		apply_range(child,begin,end,margin)

static func lod0(node:Node)->void:
	apply_range(node,0.0,LOD0_END,FADE0)

static func lod1(node:Node)->void:
	apply_range(node,LOD1_BEGIN,LOD1_END,FADE1)

static func lod2(node:Node)->void:
	apply_range(node,LOD2_BEGIN,LOD2_END,FADE2)

static func lod3(node:Node)->void:
	apply_range(node,LOD3_BEGIN,LOD3_END,FADE3)

static func hlod(node:Node)->void:
	apply_range(node,HLOD_BEGIN,HLOD_END,FADE_HLOD)

static func instance_mesh(path:String)->Node3D:
	if ResourceLoader.exists(path):
		var packed:Resource=load(path)
		if packed is PackedScene:
			return (packed as PackedScene).instantiate() as Node3D
	return null

static func fallback_box(size:Vector3, color:Color, glow:=0.0)->MeshInstance3D:
	var mesh:=MeshInstance3D.new()
	var box:=BoxMesh.new()
	box.size=size
	mesh.mesh=box
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=color
	mat.roughness=0.78
	if glow>0.0:
		mat.emission_enabled=true
		mat.emission=color
		mat.emission_energy_multiplier=glow
	mesh.material_override=mat
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh
