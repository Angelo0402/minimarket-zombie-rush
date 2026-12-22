extends "res://tests/open_world_endless_title_smoke.gd"
const Visibility:=preload("res://levels/d1_spawn_visibility.gd")

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	while g.intro_playing: await process_frame
	g.set_process(false)
	if not await clear_round():
		quit(1)
		return
	g.player.position=Vector3(0,0,87.5)
	g.yaw=0.
	g.move_camera()
	g.wave=10
	g.process_wave(g.wave_delay+.01)
	var boss:Node3D
	for i in 120:
		g.process_wave(.10)
		for a in g.wave_actors:
			if a.has_meta("street_boss"):
				boss=a
				break
		if is_instance_valid(boss): break
	if not is_instance_valid(boss):
		print("NORTH BOSS no safe candidate")
		quit(1)
		return
	var site:Vector3=boss.get_meta("street_boss_spawn")
	var camera:Camera3D=g.camera
	var gap:float=site.distance_to(g.player.position)
	var hidden:bool=gap>=10. and gap<=24. and site.z>=64.5 and Visibility.hidden(camera,camera.get_frustum(),camera.global_position-camera.global_basis.z*3.,site,g.d1_opaque_spawn_cover,1.55,3.90)
	# Clear any naturally started cast before staging isolated pursuit/melee.
	g.BossFire.clear(boss)
	boss.set_meta(&"boss_fire_cooldown",9999.)
	var start:Vector3=boss.position
	g.horde_delay=99.
	for i in 60: g.process_wave(1./60.)
	var pursuit:bool=boss.position.distance_to(g.player.position)<start.distance_to(g.player.position)-.2
	# Center/path clearance against the paid gate, which remains locked.
	# This verifies authoritative collision, not pixel clearance of giant limbs.
	boss.position=Vector3(-7.30,0,90.25)
	var goal:=Vector3(-13.5,0,90.25)
	for i in 30:
		g.step_around_cars(boss,Vector3.LEFT,.15,goal)
	var gate:bool=boss.position.x>-8.23 and not g.service_gate.purchased
	print("NORTH BOSS site=",site," hidden=",hidden," chase=",pursuit," gate=",gate)
	quit(0 if hidden and pursuit and gate else 1)
