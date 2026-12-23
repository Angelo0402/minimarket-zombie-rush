extends RefCounted
## Original, geometry-only hit particles. Callers own tint, lifetime and pooling.
const VARIANTS := 4
const EDGE := 24
static var _drops:Dictionary={}
static var _stains:Dictionary={}

static func droplet(parent:Node3D,at:Vector3,size:Vector3,material:Material,variant:int)->MeshInstance3D:
	var key:=posmod(variant,VARIANTS)
	if not _drops.has(key):
		var sphere:=SphereMesh.new()
		sphere.radius=.5
		sphere.height=1.
		sphere.radial_segments=8+key%2
		sphere.rings=3
		_drops[key]=sphere
	var node:=_place(parent,at,size,material,_drops[key])
	node.rotation.z=(float(key)-1.5)*.13
	return node

static func splat(parent:Node3D,at:Vector3,size:Vector2,material:Material,variant:int,vertical:bool=false)->MeshInstance3D:
	var key:=posmod(variant,VARIANTS)
	if not _stains.has(key):
		_stains[key]=_fan(key)
	# Fan lies on XZ; rotation carries its +Y normal towards +Z.
	var node:=_place(parent,at,Vector3(size.x,1.,size.y),material,_stains[key])
	if vertical:node.rotation.x=PI*.5
	return node

static func _place(parent:Node3D,at:Vector3,size:Vector3,material:Material,mesh:Mesh)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=material
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position=at
	node.scale=size
	parent.add_child(node)
	return node

static func _fan(key:int)->ArrayMesh:
	var verts:=PackedVector3Array([Vector3.ZERO])
	var norms:=PackedVector3Array([Vector3.UP])
	var uvs:=PackedVector2Array([Vector2(.5,.5)])
	var indices:=PackedInt32Array()
	var phase:=float(key)*1.71
	for i in EDGE:
		var a:=TAU*float(i)/float(EDGE)
		var r:=.36+.067*sin(3.*a+phase)+.041*sin(5.*a-phase*.8)+.021*cos(7.*a+phase)
		var p:=Vector3(r*cos(a),0.,r*sin(a))
		verts.append(p)
		norms.append(Vector3.UP)
		uvs.append(Vector2(p.x+.5,p.z+.5))
		# Clockwise seen from above, matching Godot's front-face convention.
		indices.append(0)
		indices.append(i+1)
		indices.append((i+1)%EDGE+1)
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_NORMAL]=norms
	arrays[Mesh.ARRAY_TEX_UV]=uvs
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh
