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
	ok=ok and batches.size()==28 and art.get_node("VM_label").multimesh.instance_count>=192
	var motifs := 0
	for kind in 3:
		var data := {}
		preload("res://levels/reference_market_art.gd").pack_front(data,0,0,0,.3,"red",kind,true)
		var label:Transform3D = data["label"][0]
		var size:=label.basis.get_scale()
		if kind==0 and is_equal_approx(size.y,.3*.48): motifs+=1
		if kind==1 and absf(label.basis.y.z)>.001: motifs+=1
		if kind==2 and is_equal_approx(size.x,.197) and is_equal_approx(size.z,.186): motifs+=1
	ok=ok and motifs==3
	var initial:Vector3=g.player.position
	for target in [Vector3(0,0,7.8), Vector3(3.5,0,7.8), Vector3(3.5,0,3.5)]:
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
	print("SHELF path initial=",initial," final=",g.player.position," batches=",batches.size()," pass=",ok)
	quit(0 if ok else 1)

