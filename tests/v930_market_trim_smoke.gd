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
	var ok:bool = art != null and g.map_boxes.size()==351 and hash(var_to_bytes(g.map_boxes))==3004123982 and g.find_children("*","Light3D",true,false).size()==38
	var live_edge = art.get_node("VM_edge").multimesh.instance_count
	var data:Dictionary={}
	var probe=Node3D.new()
	preload("res://levels/reference_market_art.gd").living_store(probe,data,true)
	var old:Dictionary={}
	preload("res://levels/reference_market_art.gd").living_store(probe,old,false)
	probe.free()
	var pieces:=0
	for i in 4:
		pieces+=matches(data.edge,Vector3(-4.87+1.74*i,.203,-8.758),Vector3(1.714,.342,.094))
	pieces+=matches(data.edge,Vector3(-2.26,.399,-8.755),Vector3(6.96,.042,.10))
	pieces+=matches(data.frame,Vector3(-2.26,.21,-8.83),Vector3(6.96,.42,.05))
	print("edge instances=",live_edge," delta=",data.edge.size()-old.edge.size())
	ok=ok and live_edge==62 and data.edge.size()-old.edge.size()==5
	var initial:Vector3=g.player.position
	var crossed_in:=false
	var crossed_out:=false
	for target in [Vector3(0,0,7.8), Vector3(0,0,13.0)]:
		for i in 1200:
			var diff:Vector3=target-g.player.position
			diff.y=0
			if diff.length()<.2: break
			var local:Vector3=Basis(Vector3.UP,-g.yaw)*diff.normalized()
			g.stick=Vector2(local.x,local.z)
			await process_frame
		if target.z<9: crossed_in=g.player.position.z<8.1
		else: crossed_out=g.player.position.z>12.7
	g.stick=Vector2.ZERO
	ok=ok and pieces==6 and crossed_in and crossed_out and g.district==1
	print("ARCH pieces=",pieces," initial=",initial," final=",g.player.position," in/out=",crossed_in,"/",crossed_out," pass=",ok)
	quit(0 if ok else 1)

func matches(batch:Array,p:Vector3,size:Vector3)->int:
	var n:=0
	for t:Transform3D in batch:
		if t.origin.is_equal_approx(p) and t.basis.get_scale().is_equal_approx(size): n+=1
	return n
