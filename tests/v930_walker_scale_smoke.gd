extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g = current_scene
	var frames := 0
	while g.intro_playing and frames < 1000:
		await process_frame
		frames += 1
	if g.district != 1 or g.intro_playing:
		quit(1)
		return
	var camera:Camera3D = g.camera
	var before := camera.transform
	var site := Vector3(0, 0, 13.5)
	g.spawn_wave_actor("walker",site,0)
	var w:Node3D = g.wave_actors.back()
	var rig := w.get_node("CharacterSkeleton") as Skeleton3D
	var keep: Array[Vector3] = []
	for kind in ["runner", "brute"]:
		g.spawn_wave_actor(kind,site + Vector3(0,0,3.0 + keep.size()*2.0),1)
		keep.append(g.wave_actors.back().get_node("CharacterSkeleton").scale)
	g.spawn_wave_actor("brute",site + Vector3(0,0,7),2,true)
	var boss:Node3D = g.wave_actors.back()
	var inventory_ok:bool = keep == [Vector3.ONE,Vector3.ONE] and boss.get_node("CharacterSkeleton").scale == Vector3.ONE
	var origin_hp:int = w.get_meta("hp")
	var contact: Dictionary = g.nearest_contact(site+Vector3(0,1,-1.1),site+Vector3(0,1,0.1))
	if contact.get("actor") == w:
		g.hit_wave_enemy(w,contact.point,1,Vector3.BACK)
	var routes_ok := w.position == site and w.scale == Vector3.ONE and float(w.get_meta("speed")) == 1.24
	var cam_ok: bool = camera == g.camera and camera.current and is_equal_approx(camera.fov,65.0) and camera.transform == before
	var hits_ok: bool = contact.get("actor") == w and int(w.get_meta("hp")) == origin_hp-1
	var shape_ok:bool = rig.scale.is_equal_approx(Vector3.ONE * 0.88)
	var ok:=inventory_ok and routes_ok and cam_ok and hits_ok and shape_ok
	print("D1 walker art=",rig.scale," root=",w.scale," hit=",hits_ok," camera=",cam_ok," special rigs=",inventory_ok," routes=",routes_ok," pass=",ok)
	quit(0 if ok else 1)
