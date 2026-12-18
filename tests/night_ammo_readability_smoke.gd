extends SceneTree

func _initialize()->void:
	call_deferred("run")

func make_safe()->Node3D:
	var arena:Node3D=load("res://levels/night_district.tscn").instantiate()
	root.add_child(arena)
	arena.set_process(false)
	arena.intro_playing=false
	arena.set_camera_mode(true)
	return arena

func visible_text(g:Node3D)->Array[String]:
	var result:Array[String]=[]
	for crate:Node3D in g.ammo_drops:
		var label:=crate.get_node("AmmoDropLabel") as Label3D
		if label.visible:
			result.append(label.text)
	return result

func run()->void:
	var g:=make_safe()
	await process_frame
	var origin:Vector3=g.player.position
	var right:Vector3=g.camera.global_basis.x.normalized()
	var across:=Vector3(right.x,0,right.z).normalized()
	g.spawn_ammo_drop(origin+across*0.38)
	g.spawn_ammo_drop(origin+across*1.46)
	g.spawn_ammo_drop(origin-across*4.5)
	g.pistol_ammo=12
	g.update_ammo_drops(0.0)
	var text:=visible_text(g)
	var checks:={"one_cluster_one_separate":text.count("MAX AMMO ×2")==1 and text.count("MAX AMMO")==1,"three_crates_untouched_at_full_ammo":g.ammo_drops.size()==3}
	var singleton:Node3D=g.ammo_drops.back()
	checks["icon_meshes_retained"]=singleton.get_children().filter(func(n): return n is MeshInstance3D).size()==4
	g.pistol_ammo=1
	g.update_ammo_drops(0.0)
	text=visible_text(g)
	checks["same_pickup_refill_and_cluster_recount"]=g.pistol_ammo==12 and g.ammo_drops.size()==2 and text.count("MAX AMMO")==2
	g.set_camera_mode(false)
	g.yaw=0.0
	g.move_camera()
	var behind:Vector3=g.camera.global_position+g.camera.global_basis.z*3.0
	g.spawn_ammo_drop(behind)
	g.refresh_night_ammo_labels()
	var last:Node3D=g.ammo_drops.back()
	checks["no_labels_behind_camera"]=not last.get_node("AmmoDropLabel").visible
	g.queue_free()
	await process_frame
	var regular:Node3D=load("res://main.tscn").instantiate()
	root.add_child(regular)
	regular.set_process(false)
	var regular_pos:Vector3=regular.player.position+Vector3(0,0,4)
	regular.spawn_ammo_drop(regular_pos)
	regular.spawn_ammo_drop(regular_pos)
	regular.update_ammo_drops(0.0)
	checks["non_night_unchanged"]=visible_text(regular).count("MAX AMMO")==2
	regular.queue_free()
	await process_frame
	await process_frame
	print("NIGHT_AMMO_READABILITY ",JSON.stringify(checks))
	quit(1 if checks.values().has(false) else 0)
