extends Node3D
## A visual-only optional skin. Gameplay remains on the original wave actor.
const MODELS := {&"female": "res://art/zombies/zombie-female-godot.glb", &"male": "res://art/zombies/zombie-male-godot.glb", &"depot": "res://art/zombies/zombie-male-godot.glb", &"runner": "res://art/zombies/zombie-male-godot.glb"}
const FACE_DETAILS := "res://zombie_face_details.gd"
const TIMELINE := preload("res://zombie_attack_timeline.gd")
const CLIPS := [&"Idle", &"Walk", &"Punch", &"RecieveHit", &"Defeat"]
const RUN_BONES := [&"Body",&"Torso",&"UpperArm.L",&"UpperArm.R",&"LowerArm.L",&"LowerArm.R",&"UpperLeg.L",&"UpperLeg.R",&"LowerLeg.L",&"LowerLeg.R"]
const RUN_CYCLE_METRES:=1.05
var runner_rig:Skeleton3D
var runner_procedural:=false
var runner_axes:Array[Vector3]=[]
var runner_indices:Array[int]=[]

var actor: Node3D
var player: AnimationPlayer
var names := {}
var current: StringName
var old_position := Vector3.ZERO
var clock := 0.0
static var fitted_bounds := {}

static func install(target: Node3D, variant: StringName = &"female") -> bool:
	var model := String(MODELS.get(variant, ""))
	if model.is_empty() or not ResourceLoader.exists(model):
		return false
	var scene := load(model) as PackedScene
	if scene == null:
		return false
	var source := scene.instantiate() as Node3D
	if source == null:
		return false
	var animations := source.find_children("*", "AnimationPlayer", true, false)
	var meshes := source.find_children("*", "MeshInstance3D", true, false)
	var skeletons := source.find_children("*", "Skeleton3D", true, false)
	var fallback := target.get_node_or_null("CharacterSkeleton") as Skeleton3D
	if animations.size() != 1 or meshes.is_empty() or skeletons.size() != 1 or fallback == null or not source.find_children("*", "CollisionObject3D", true, false).is_empty():
		source.free()
		return false
	var skin:Node3D = load("res://zombie_variant_skin.gd").new()
	skin.player = animations[0]
	for required in CLIPS:
		for actual in skin.player.get_animation_list():
			if String(actual) == String(required) or String(actual).get_slice("|", String(actual).get_slice_count("|") - 1) == String(required) or String(actual).ends_with("_" + String(required)):
				skin.names[required] = StringName(actual)
				break
		if not skin.names.has(required):
			source.free()
			skin.free()
			return false
	if variant==&"runner":
		skin.runner_rig=skeletons[0] as Skeleton3D
		for bone_name in RUN_BONES:
			var idx:int=skin.runner_rig.find_bone(bone_name)
			if idx<0 and bone_name==&"Body":
				idx=skin.runner_rig.find_bone(&"Body_2")
			if idx<0:
				source.free()
				skin.free()
				return false
			skin.runner_indices.append(idx)
		for actual in skin.player.get_animation_list():
			if String(actual).get_slice("|",String(actual).get_slice_count("|")-1)=="Run":
				skin.names[&"Run"]=StringName(actual)
				break
		if not skin.names.has(&"Run"):
			skin.names[&"Run"]=skin.names[&"Walk"]
			skin.runner_procedural=true
	var rig_variant:=&"male" if variant in [&"depot",&"runner"] else variant
	var bounds := _skinned_bounds(meshes[0] as MeshInstance3D, rig_variant)
	if bounds.size.y < 0.25 or not bounds.size.is_finite():
		source.free()
		skin.free()
		return false
	var fit := minf(1.72 / bounds.size.y, minf(0.98 / maxf(bounds.size.x,0.001), 0.78 / maxf(bounds.size.z,0.001)))
	source.scale *= fit
	source.position -= Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z) * fit
	skin.name = "QuaterniusZombieVisual"
	skin.set_meta(&"variant", variant)
	skin.process_priority = 90
	skin.actor = target
	skin.old_position = target.global_position
	target.add_child(skin)
	skin.add_child(source)
	if variant==&"runner":
		var anatomical_axis:Vector3=skin.runner_rig.global_basis.inverse()*target.global_basis.x.normalized()
		for idx:int in skin.runner_indices:
			var rest:Transform3D=skin.runner_rig.get_bone_global_rest(idx)
			skin.runner_axes.append((rest.basis.inverse()*anatomical_axis).normalized())
		skin.set_meta(&"runner_animation_derived",skin.runner_procedural)
		var runner_path:="res://levels/zombie_runner_variant_art.gd"
		if ResourceLoader.exists(runner_path):
			var runner_art:=load(runner_path) as Script
			skin.set_meta(&"runner_details",runner_art!=null and runner_art.has_method(&"install") and bool(runner_art.call(&"install",source)))
	skin.position.y = (target.get_node("Body") as Node3D).position.y
	skin._pose(&"Idle", 0.0, true)
	# Decoration is optional: an unsupported head joint keeps the adopted model
	# exactly as before, and never changes its clips, fallback, or gameplay.
	if ResourceLoader.exists(FACE_DETAILS):
		var details := load(FACE_DETAILS) as Script
		if details != null and details.has_method(&"install"):
			skin.set_meta(&"face_details", bool(details.call(&"install", skeletons[0] as Skeleton3D, rig_variant)))
	if variant==&"depot":
		var depot_art:=load("res://levels/zombie_depot_variant_art.gd") as Script
		var decorated:=depot_art!=null and depot_art.has_method(&"install") and bool(depot_art.call(&"install",source))
		skin.set_meta(&"depot_details",decorated)
		if not decorated:
			skin.set_meta(&"variant",&"male")
	# Only hide fallback after validating all required visuals and clips.
	fallback.hide()
	return true

static func _skinned_bounds(mesh: MeshInstance3D, variant: StringName = &"female") -> AABB:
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

func _process(dt: float) -> void:
	var displacement := actor.global_position - old_position
	old_position = actor.global_position
	displacement.y = 0.0
	var living := String(actor.get_meta("combat_pose", "idle")) != TIMELINE.DEAD
	var body := actor.get_node("Body") as Node3D
	var legacy := actor.get_node("CharacterSkeleton") as Skeleton3D
	position = legacy.position + (body.position if living else Vector3.ZERO)
	if actor.has_meta(&"entry_elapsed") and living:
		_pose(&"Idle", 0.0, true)
		return
	if not living:
		_cycle(&"Defeat", dt * 2.4, false)
		return
	# A window board swing uses the authored Punch clip, but cannot enter
	# the gameplay attack timeline. The committed visual beat is 70% clip.
	var breach_progress:=float(actor.get_meta(&"window_breach_progress",-1.0))
	if breach_progress>=0.0:
		_pose(&"Punch",clampf(breach_progress,0.0,1.0)*_length(&"Punch")*0.70,false)
		return
	var attack := float(actor.get_meta("attack",-1.0))
	if attack >= 0.0:
		var timing := TIMELINE.attack_shape(String(actor.get_meta("kind","walker")))
		var total := timing.x + timing.y + timing.z
		_pose(&"Punch", clampf(attack / total,0.0,1.0) * _length(&"Punch"), false)
		return
	var stagger := float(actor.get_meta("vfx_stagger_age",1.0))
	if stagger < 0.94:
		_pose(&"RecieveHit", clampf(stagger / 0.94,0.0,1.0) * _length(&"RecieveHit"), false)
		return
	if is_instance_valid(runner_rig):
		var distance:=displacement.length()
		var running:=distance/maxf(dt,0.0001)>0.22
		# The developer mirror consumes host stride; it never chooses a path.
		if bool(actor.get_meta(&"wave_visual_only",false)):
			var measured_stride:=clampf(float(actor.get_meta(&"wave_threat_stride",0.0)),0.0,1.0)
			running=measured_stride>0.0873
			distance=measured_stride*2.52*dt
		_cycle(&"Run" if running else &"Idle",distance*_length(&"Run")/RUN_CYCLE_METRES if running else dt,true)
		if running and runner_procedural:
			_shape_runner_pose()
		return
	var moving := displacement.length_squared() > 0.000004
	_cycle(&"Walk" if moving else &"Idle", displacement.length()*1.1 if moving else dt, true)

func _shape_runner_pose()->void:
	# An in-place, game-authored run treatment of the licensed Walk. These
	# rotation tracks are sampled immediately above, so offsets never accumulate.
	# The combat root, attack metadata and model translation are untouched.
	var beat:=clock/_length(&"Run")*TAU
	var left:=sin(beat)
	var right:=sin(beat+PI*0.89)
	var angles:=[0.19,0.14+sin(beat*2.0)*0.045,0.14+right*0.23,-0.10+left*0.29,-0.18+right*0.13,-0.12+left*0.20,left*0.17,right*0.19,maxf(0.0,-left)*0.22,maxf(0.0,-right)*0.25]
	for i in runner_indices.size():
		var idx:=runner_indices[i]
		var base:=runner_rig.get_bone_pose_rotation(idx)
		runner_rig.set_bone_pose_rotation(idx,(base*Quaternion(runner_axes[i],float(angles[i]))).normalized())


func _length(key: StringName) -> float:
	return player.get_animation(names[key]).length

func _cycle(key: StringName, increment: float, loop: bool) -> void:
	var next := increment if key != current else clock + increment
	_pose(key, next, loop)

func _pose(key: StringName, at: float, loop: bool) -> void:
	if key != current:
		player.play(names[key])
		player.pause()
		current = key
	var end := maxf(0.001,_length(key)-0.001)
	clock = fposmod(at,end) if loop else clampf(at,0.0,end)
	player.seek(clock,true,true)
