extends SceneTree

func _initialize()->void:
	call_deferred("run")

func ride(lift)->bool:
	if not lift.request(): return false
	for i in 400:
		await process_frame
		if not lift.riding: return true
	return false

func walk(g, goal:Vector3)->bool:
	for i in 500:
		var diff:Vector3=goal-g.player.position
		diff.y=0
		if diff.length()<.14:
			g.stick=Vector2.ZERO
			return true
		var local:=Basis(Vector3.UP,-g.yaw)*diff.normalized()
		g.stick=Vector2(local.x,local.z)
		await process_frame
	g.stick=Vector2.ZERO
	return false

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	for i in 1000:
		if not g.intro_playing: break
		await process_frame
	var lift=g.tower_lift
	g.player.position=Vector3(14.5,0,84)
	g.money=89
	g.health=76
	# Geometry-only inspection holds the real pending wave, not a production freeze.
	g.horde_delay=999.
	for actor in g.wave_actors:actor.set_meta("speed",0.)
	var player=g.player
	var hud=g.night_hud
	var state=[g.wave,g.money,g.health]
	var up:bool=await ride(lift)
	var landing:bool=up and lift.upstairs and g.tower_landing.is_visible_in_tree()
	for actor in g.wave_actors:actor.set_meta("swing",999.)
	var aisle:bool=await walk(g,Vector3(59.5,0,77.4))
	var from:Vector3=g.player.position
	var cabinet:Vector3=g.constrain_move(from,Vector3(63.2,0,77.4))
	var blocked:bool=cabinet.x>60.0 and cabinet.x<62.0
	var deep:bool=await walk(g,Vector3(59.5,0,75))
	var wall:Vector3=g.constrain_move(g.player.position,Vector3(59.5,0,70))
	var bounded:bool=wall.z>=74.4 and wall.z<74.7
	var returned:bool=await walk(g,Vector3(57.2,0,84))
	var down:bool=await ride(lift)
	var safe:bool=g==current_scene and not lift.upstairs and not g.tower_landing.is_visible_in_tree() and g.player.position.distance_to(Vector3(14.5,0,84))<1 and player==g.player and hud==g.night_hud and state==[g.wave,g.money,g.health]
	print("arcade_room landing=",landing," aisle=",aisle," cabinet_x=",cabinet.x," deep=",deep," wall_z=",wall.z," return=",returned and down," state=",safe)
	quit(0 if landing and aisle and deep and blocked and bounded and returned and down and safe else 1)
