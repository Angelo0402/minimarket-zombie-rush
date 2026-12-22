extends RefCounted
## Visual replacement on the existing combat actor. Never remove its driver nodes.
const MODEL := "res://art/zombies/muse/cajero_nocturno.glb" # zombie10 fallback; old male slot deleted 2026-12-22
const CANDIDATE := "res://art/zombies/vinish-brute.glb"
const ALIASES := {&"Punch":"Attack",&"RecieveHit":"Hit",&"Defeat":"Death"}
const CLIPS := [&"Idle", &"Walk", &"Punch", &"RecieveHit", &"Defeat"]
static var fitted_bounds := {}

static func equip(actor: Node3D) -> bool:
	if actor.has_meta(&"boss_visual"):
		return true
	if ResourceLoader.exists(CANDIDATE) and _mount(actor,CANDIDATE,true): return true
	return _mount(actor,MODEL,false)

static func _mount(actor:Node3D,path:String,is_candidate:bool)->bool:
	var legacy := actor.get_node_or_null("CharacterSkeleton") as Skeleton3D
	if legacy == null or not ResourceLoader.exists(path):
		return false
	var packed := load(path) as PackedScene
	if packed == null:
		return false
	var source := packed.instantiate() as Node3D
	var meshes := source.find_children("*","MeshInstance3D",true,false)
	var rigs := source.find_children("*","Skeleton3D",true,false)
	var players := source.find_children("*","AnimationPlayer",true,false)
	if meshes.size()!=1 or rigs.size()!=1 or players.size()!=1:
		source.free()
		return false
	var mesh := meshes[0] as MeshInstance3D
	var rig := rigs[0] as Skeleton3D
	var player := players[0] as AnimationPlayer
	var clips := {}
	for key in CLIPS:
		var wanted:=String(ALIASES.get(key,key))
		for name_ in player.get_animation_list():
			if String(name_) == wanted or String(name_).ends_with("|"+wanted) or String(name_).ends_with("_"+wanted):
				clips[key] = name_
				break
	if clips.size()!=CLIPS.size() or rig.get_bone_count()!=(66 if is_candidate else 23) or mesh.skin==null or mesh.get_node_or_null(mesh.skeleton)!=rig:
		source.free()
		return false
	if is_candidate:
		# The T-pose spreads both arms far beyond their playable width.
		var staging:=Node3D.new()
		actor.add_child(staging)
		staging.visible=false
		staging.add_child(source)
		player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		player.play(clips[&"Idle"])
		player.advance(0.)
		rig.force_update_all_bone_transforms()
		staging.remove_child(source)
		staging.free()
	var box := _skinned_bounds(mesh,StringName(path))
	if not box.size.is_finite() or box.size.y<0.25:
		source.free()
		return false
	var factor := minf((1.84 if is_candidate else 2.04)/box.size.y,minf(1.65/maxf(box.size.x,0.001),1.18/maxf(box.size.z,0.001)))
	var old_meshes := actor.find_children("*","MeshInstance3D",true,false)
	var mount := Node3D.new()
	mount.name = "BossWeightedVisual"
	mount.add_child(source)
	source.scale *= factor
	source.position -= Vector3(box.get_center().x,box.position.y,box.get_center().z)*factor
	actor.add_child(mount)
	if not is_candidate: preload("res://levels/open_world_boss_style.gd").apply(source)
	actor.set_meta(&"boss_model_path",path)
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.play(clips[&"Idle"])
	player.advance(0.0)
	for old in old_meshes:
		(old as MeshInstance3D).hide()
	legacy.hide()
	actor.set_meta(&"boss_visual",mount)
	actor.set_meta(&"boss_mesh",mesh)
	actor.set_meta(&"boss_rig",rig)
	actor.set_meta(&"boss_player",player)
	actor.set_meta(&"boss_clips",clips)
	return true

static func _skinned_bounds(mesh: MeshInstance3D, variant: StringName = &"male") -> AABB:
	if fitted_bounds.has(variant):
		return fitted_bounds[variant]
	var rig := mesh.get_node_or_null(mesh.skeleton) as Skeleton3D
	if rig == null or mesh.skin == null:
		return AABB()
	var skin_matrices: Array[Transform3D] = []
	for i in mesh.skin.get_bind_count():
		var bone := mesh.skin.get_bind_bone(i)
		if bone < 0:
			bone = rig.find_bone(mesh.skin.get_bind_name(i))
		if bone < 0:
			return AABB()
		skin_matrices.append(rig.get_bone_global_pose(bone) * mesh.skin.get_bind_pose(i))
	var space := Transform3D.IDENTITY
	var p:Node3D = mesh
	while p != null:
		space = p.transform * space
		p = p.get_parent() as Node3D
	var first := true
	var result := AABB()
	for i in mesh.mesh.get_surface_count():
		var arrays := mesh.mesh.surface_get_arrays(i)
		var vertices:PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var joints:PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights:PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		if vertices.is_empty() or joints.is_empty() or weights.size() != joints.size():
			return AABB()
		var per_vertex := floori(float(joints.size()) / float(vertices.size()))
		for v in vertices.size():
			var point := Vector3.ZERO
			for w in per_vertex:
				var at := v * per_vertex + w
				point += (skin_matrices[joints[at]] * vertices[v]) * weights[at]
			point = space * point
			result = AABB(point, Vector3.ZERO) if first else result.expand(point)
			first = false
	fitted_bounds[variant] = result
	return result

