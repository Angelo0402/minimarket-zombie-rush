extends SceneTree
# Same native touch path as the phone, sampled on the North Street centreline.
func _initialize()->void:
	call_deferred("run")

func press(p:Vector2,down:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.index=8
	e.position=p
	e.pressed=down
	root.push_input(e,true)

func drag(p:Vector2,delta:Vector2)->void:
	var e:=InputEventScreenDrag.new()
	e.index=8
	e.position=p
	e.relative=delta
	root.push_input(e,true)

func sample(g:Node,origin:Vector2,axis:Vector2)->float:
	g.player.position=Vector3(0,0,75)
	var start:Vector3=g.player.position
	press(origin,true)
	var offset:=axis*100.0
	drag(origin+offset,offset)
	for i in 12:
		g._process(1.0/60)
	press(origin+offset,false)
	g._process(1.0/60)
	return start.distance_to(g.player.position)/0.2

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	for i in 1000:
		if not g.intro_playing: break
		await process_frame
	g.set_process(false)
	var p:=root.get_visible_rect().size*Vector2(.30,.48)
	var forward:=sample(g,p,Vector2.UP)
	var sideways:=sample(g,p,Vector2.RIGHT)
	var back:=sample(g,p,Vector2.DOWN)
	var last:Vector3=g.player.position
	for i in 6: g._process(1.0/60)
	var ok:bool=g.is_open_world_run() and sideways>2.0 and absf(sideways-back)<0.12 and forward>sideways*1.15 and g.player.position.distance_to(last)<.002
	print("AUTO SPRINT native touch: m/s forward=",forward," side=",sideways," back=",back," no drift=",g.player.position.distance_to(last)," pass=",ok)
	quit(0 if ok else 1)
