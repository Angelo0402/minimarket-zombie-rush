extends RefCounted
## Presentation mount only, no changes to zombie10 GLB/rig, actor hitbox,
## vertical scale, health, gait, or collision. Shared outline one extra pass
## per existing surface, depth test remains enabled so walls hide enemies.
const Outline:=preload("res://levels/open_world_zombie_outline.gdshader")
const WIDTH:=1.17
const DEPTH:=1.11
static var outline:ShaderMaterial
static var styled:Dictionary={}
static func apply(actor:Node3D)->bool:
	if actor.get_meta(&"zombie_readability",false):return true
	var mount:=actor.get_meta(&"walker_visual",null) as Node3D
	var mesh:=actor.get_meta(&"walker_mesh",null) as MeshInstance3D
	if not is_instance_valid(mount) or not is_instance_valid(mesh) or not mesh.mesh:return false
	if not outline:
		outline=ShaderMaterial.new()
		outline.shader=Outline
		outline.set_shader_parameter("outline_width",.018)
		outline.set_shader_parameter("outline_color",Color(.80,.64,.39))
	for i in mesh.mesh.get_surface_count():
		var base:Material=mesh.get_active_material(i)
		if not is_instance_valid(base):continue
		# Never mutate source materials; cache private overrides by identity.
		var id:=base.get_instance_id()
		var lit:Material=styled.get(id)
		if not is_instance_valid(lit):
			lit=base.duplicate() as Material
			# Preserve any prior pass instead of overwriting it: current normal
			# zombie10 imports have no next pass, but a future asset may.
			if not lit.next_pass:
				lit.next_pass=outline
			else:
				var pass_copy:=lit.next_pass.duplicate() as Material
				pass_copy.next_pass=outline
				lit.next_pass=pass_copy
			styled[id]=lit
		mesh.set_surface_override_material(i,lit)
	mount.scale*=Vector3(WIDTH,1.,DEPTH)
	if actor.has_meta(&"walker_idle_bounds"):
		var b:AABB=actor.get_meta(&"walker_idle_bounds")
		actor.set_meta(&"walker_idle_bounds",AABB(b.position*Vector3(WIDTH,1.,DEPTH),b.size*Vector3(WIDTH,1.,DEPTH)))
	actor.set_meta(&"zombie_readability",true)
	return true
