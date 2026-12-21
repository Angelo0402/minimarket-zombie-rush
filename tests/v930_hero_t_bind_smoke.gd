extends SceneTree
const Rig = preload("res://tools/hero_t_bind_rig.gd")
const Bake = preload("res://tools/hero_t_bind_mesh.gd")
var failed := false

func check(value: bool, label: String) -> void:
	if not value:
		failed = true
		push_error(label)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var source: Skeleton3D = current_scene.player.get_node("CharacterSkeleton")
	var shell := source.get_node_or_null("OrganicSurvivorSkin") as MeshInstance3D
	if not shell or not shell.skin:
		push_error("Missing active organic skinned hero")
		quit(1)
		return
	var previous: Array[Transform3D] = []
	var rests: Array[Transform3D] = []
	for i in source.get_bone_count():
		previous.append(source.get_bone_pose(i))
		rests.append(source.get_bone_rest(i))
	var target := Rig.build(source)
	if not target:
		quit(1)
		return
	var model := Bake.build(source, shell, target)
	if not model:
		target.free()
		quit(1)
		return
	target.add_child(model)
	for side in ["L", "R"]:
		var sign_x := -1.0 if side == "L" else 1.0
		var outward := Vector3(sign_x,0,0)
		var chain := ["Arm_"+str(side),"Forearm_"+str(side),"Hand_"+str(side)]
		for j in 2:
			var a := target.get_bone_global_rest(target.find_bone(chain[j])).origin
			var b := target.get_bone_global_rest(target.find_bone(chain[j+1])).origin
			check((b-a).normalized().dot(outward)>0.995,"Arm not horizontal/outward: "+str(chain[j]))
	for i in source.get_bone_count():
		check(source.get_bone_pose(i)==previous[i] and source.get_bone_rest(i)==rests[i],"Source modified")
	check(model.skin.get_bind_count()==shell.skin.get_bind_count(),"Bind count changed")
	for i in model.skin.get_bind_count():
		var bone := model.skin.get_bind_bone(i)
		check((target.get_bone_global_rest(bone)*model.skin.get_bind_pose(i)).is_equal_approx(Transform3D.IDENTITY),"Nonidentity rest skin")
	var moved := 0
	var colored_vertices := 0
	var vertices := 0
	check(shell.mesh.get_surface_count()==model.mesh.get_surface_count(),"Lost surfaces")
	for i in model.mesh.get_surface_count():
		var a := shell.mesh.surface_get_arrays(i)
		var b := model.mesh.surface_get_arrays(i)
		check(a[Mesh.ARRAY_WEIGHTS]==b[Mesh.ARRAY_WEIGHTS] and a[Mesh.ARRAY_BONES]==b[Mesh.ARRAY_BONES],"Weights or bone ids changed")
		check(a[Mesh.ARRAY_VERTEX].size()==b[Mesh.ARRAY_VERTEX].size(),"Topology count changed")
		check(a[Mesh.ARRAY_INDEX]==b[Mesh.ARRAY_INDEX] and a[Mesh.ARRAY_TEX_UV]==b[Mesh.ARRAY_TEX_UV],"Indices or UVs changed")
		check(a[Mesh.ARRAY_COLOR]==b[Mesh.ARRAY_COLOR],"Vertex colors changed")
		check(shell.mesh.surface_get_name(i)==model.mesh.surface_get_name(i),"Surface name changed")
		check(shell.get_active_material(i)==model.get_active_material(i),"Active material changed")
		if a[Mesh.ARRAY_COLOR] is PackedColorArray:
			colored_vertices+=a[Mesh.ARRAY_COLOR].size()
		for j in b[Mesh.ARRAY_VERTEX].size():
			var p: Vector3 = b[Mesh.ARRAY_VERTEX][j]
			var n: Vector3 = b[Mesh.ARRAY_NORMAL][j]
			check(p.is_finite() and n.is_finite() and n.length_squared()>0.8,"Invalid geometry")
			if p.distance_to(a[Mesh.ARRAY_VERTEX][j])>0.01:
				moved+=1
			vertices+=1
	check(moved>0,"T skin not rebaked")
	check(colored_vertices>0,"Missing source cloth vertex colors")
	print("T_BIND_SMOKE pass=",not failed," vertices=",vertices," rebaked=",moved," binds=", model.skin.get_bind_count()," colored=",colored_vertices)
	target.free()
	quit(1 if failed else 0)
