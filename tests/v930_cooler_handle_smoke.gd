extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g = current_scene
	var art = g.find_child("ReferenceMarketArt",true,false)
	var ok:bool = art != null and g.map_boxes.size()==360 and hash(var_to_bytes(g.map_boxes))==1696296392 and g.find_children("*","Light3D",true,false).size()==38
	var batches=art.find_children("VM_*","MultiMeshInstance3D",false,false)
	var edges:int=art.get_node("VM_edge").multimesh.instance_count
	ok=ok and batches.size()==28 and edges==74 and art.get_node("VM_cooler_kick_led").multimesh.instance_count==6
	var initial:Vector3=g.player.position
	for target in [Vector3(0,0,7.8), Vector3(-3.5,0,7.8), Vector3(-3.5,0,3.5)]:
		for i in 1200:
			var diff:Vector3=target-g.player.position
			diff.y=0
			if diff.length()<.2: break
			var local:Vector3=Basis(Vector3.UP,-g.yaw)*diff.normalized()
			g.stick=Vector2(local.x,local.z)
			await process_frame
		ok=ok and g.player.position.distance_to(target)<.25
	g.stick=Vector2.ZERO
	ok=ok and g.district==1
	print("COOLER path initial=",initial," final=",g.player.position," edge instances=",edges," batches=",batches.size()," pass=",ok)
	quit(0 if ok else 1)

