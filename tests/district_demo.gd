extends SceneTree
var t:=0.0
var phase:=0
var first:=false
var second:=false
var intro:=false
var yard:Node

func _initialize()->void:
	call_deferred("launch")

func launch()->void:
	yard=load("res://menu/title.tscn").instantiate()
	root.add_child(yard)
	current_scene=yard
	process_frame.connect(frame)

func promote(game:Node)->void:
	game.wave=3
	for actor in game.wave_actors.duplicate():
		game.hit_wave_enemy(actor,actor.position+Vector3.UP,99)
	game.player.position=game.exit_position()
	game.process_wave(0.016)

func frame()->void:
	t+=1.0/30.0
	if phase==0 and t>0.93:
		phase=1
		yard.play.pressed.emit()
		return
	if not is_instance_valid(current_scene) or phase==0:
		return
	var g:Node=current_scene
	match int(g.get("district")):
		1:
			intro=intro or g.intro_playing
			if phase==1 and t>4.73 and not g.intro_playing:
				phase=2
				promote(g)
		2:
			if phase==2 and t>5.10:
				phase=3
				promote(g)
		3:
			if phase==3:
				first=true
				phase=4
				g.announce("FROZEN DEPOT",1.70)
				g.yaw=-0.30
			if phase==4:
				g.stick=Vector2(0.22,-0.62)
				g.yaw=lerpf(g.yaw,0.43,0.019)
				if t>9.72:
					phase=5
					g.stick=Vector2.ZERO
					promote(g)
		4:
			if phase==5:
				second=true
				phase=6
				g.announce("BOILER TUNNELS",1.75)
				g.yaw=0.36
			if phase==6:
				g.stick=Vector2(-0.14,-0.59)
				g.yaw=lerpf(g.yaw,-0.42,0.019)
			if t>14.7:
				print("DISTRICT CLIP ",intro and first and second," dolly=",intro," depot=",first," boiler=",second)
				quit(0 if intro and first and second else 1)
	if t>20.0:
		print("DISTRICT CLIP timeout at ",phase)
		quit(1)
