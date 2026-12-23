extends SceneTree
var g
var errors:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
	if not ok:
		errors.append(label)
		push_error(label)
func frames(n:int)->void:
	for i in n:await process_frame
func meshes(n:Node)->Array:
	var out:Array=n.find_children("*","MeshInstance3D",true,false)
	if n is MeshInstance3D:out.push_front(n)
	return out
func organic(m:MeshInstance3D)->bool:
	if not m.mesh or m.mesh is BoxMesh or m.mesh is QuadMesh or m.mesh is PlaneMesh:return false
	var coords:Dictionary={}
	for v in m.mesh.get_faces():coords[v.snapped(Vector3.ONE*.00001)]=true
	return coords.size()>8
func inspect_group(n:Node,count:int)->void:
	var parts:=meshes(n)
	check(parts.size()==count,"expected %d mesh parts, found %d"%[count,parts.size()])
	for m in parts:check(organic(m),"non-box open geometry: "+str(m.name))
	check(n.find_children("*","Light3D",true,false).is_empty() and n.find_children("*","CollisionObject3D",true,false).is_empty(),"effect added no lights/colliders")
func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	while g.intro_playing:await process_frame
	check(g.is_open_world_run(),"actual Play")
	g.set_process(false)
	var p=g.player
	var hud=g.night_hud
	g.spawn_wave_actor("walker",Vector3(0,0,99),0)
	var actor:Node3D=g.wave_actors.back()
	var hp:int=actor.get_meta("hp")
	var cash:int=g.money
	g.hit_wave_enemy(actor,actor.position+Vector3.UP,1)
	var burst:Node3D=g.get_node_or_null("BloodBurst")
	var mark:Node3D=actor.get_node_or_null("HitStain")
	if not burst or not mark:
		push_error("Missing real hit burst or actor stain")
		quit(1)
		return
	inspect_group(burst,9)
	var parts:=meshes(mark)
	check(not parts.is_empty(),"attached stain geometry")
	for m in parts:
		check(organic(m),"nonrectangular actor stain")
		var ext:Vector3=(actor.global_transform.affine_inverse()*m.global_transform*m.mesh.get_aabb()).size
		check(ext.y>ext.z,"attached stain stands vertically")
	check(actor.get_meta("hp")==hp-1 and g.money==cash,"nonlethal unchanged HP/money")
	await frames(26)
	check(not is_instance_valid(burst),"nonlethal cleanup")
	g.hit_wave_enemy(actor,actor.position+Vector3.UP,hp-1)
	burst=g.get_node_or_null("BloodBurst")
	if not burst:
		push_error("Missing lethal burst")
		quit(1)
		return
	inspect_group(burst,15)
	check(g.money==cash+10 and not g.wave_actors.has(actor) and mark==actor.get_node_or_null("HitStain"),"one attached stain, immediate single kill")
	await frames(26)
	check(not is_instance_valid(burst),"lethal cleanup")
	await frames(20)
	if g.blood_marks.is_empty():
		push_error("Missing persistent floor splat")
		quit(1)
		return
	var floor_mark:Node3D=g.blood_marks.back()
	for m in meshes(floor_mark):
		check(organic(m),"irregular floor geometry")
		var ext:Vector3=(floor_mark.global_transform.affine_inverse()*m.global_transform*m.mesh.get_aabb()).size
		check(ext.x>ext.y and ext.z>ext.y,"horizontal floor mark")
	check(not meshes(floor_mark).is_empty(),"persistent floor mesh present")
	check(floor_mark.find_children("*","Light3D",true,false).is_empty() and floor_mark.find_children("*","CollisionObject3D",true,false).is_empty(),"no floor FX light or collision")
	for i in 21:g.blood_pool(Vector3(i,0,99))
	await frames(2)
	check(g.blood_marks.size()==20 and not is_instance_valid(floor_mark),"20 pool limit and oldest removed")
	check(g.night_hud==hud and g.player==p and g.money==cash+10,"same HUD/player, no duplicate reward")
	print("ORGANIC BLOOD native errors=",errors)
	quit(0 if errors.is_empty() else 1)
