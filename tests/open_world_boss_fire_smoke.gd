extends "res://tests/open_world_endless_title_smoke.gd"
const Visibility:=preload("res://levels/d1_spawn_visibility.gd")
const YardChase:=preload("res://levels/open_world_service_yard_route.gd")

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	while g.intro_playing: await process_frame
	g.set_process(false)
	root.size=Vector2i(1560,720)
	var player=g.player
	if not await clear_round():
		quit(1)
		return
	g.wave=9 # Counter only; play actual dog wave and its intermission.
	g.process_wave(g.wave_delay+.01)
	if g.wave!=10 or not await clear_round():
		quit(1)
		return
	player.position=Vector3(29,0,135)
	var cam:Camera3D=g.camera
	cam.look_at_from_position(Vector3(29,80,135),player.position,Vector3.FORWARD)
	g.process_wave(g.wave_delay+.01)
	var reserved:int=g.wave_queue.size()
	for i in 60: g.process_wave(1./60.)
	var held:bool=g.wave==11 and reserved>0 and g.wave_actors.is_empty() and g.wave_queue.size()==reserved
	cam.look_at_from_position(Vector3(29,2.5,135),Vector3(40,1,135),Vector3.UP)
	var boss:Node3D
	for i in 120:
		g.process_wave(1./60.)
		for a in g.wave_actors:
			if a.has_meta("street_boss"): boss=a
		if boss: break
	if not boss:
		print("SERVICE YARD BOSS missing (overhead hold=",held,")")
		quit(1)
		return
	g.horde_delay=999.
	var id:=boss.get_instance_id()
	var rig:Skeleton3D=boss.get_meta(&"boss_rig")
	for mode in ["blocked","flinch","dodge","wall","hit","armor","upstairs","reset","death"]:
		g.BossFire.clear(boss)
		boss.position=Vector3(19,0,135)
		player.position=Vector3(28,0,135)
		g.health=100
		g.armor_points=20 if mode=="armor" else 0
		boss.set_meta(&"boss_fire_cooldown",0.)
		boss.set_meta(&"attack",-1.)
		if mode=="blocked":
			var cover:=AABB(Vector3(23,-1,133),Vector3(1,7,4))
			g.map_boxes.append(cover)
			for i in 60:
				g.process_wave(1./60.)
				if g.BossFire.planted(boss) or boss.has_meta(&"boss_fire_ball"): errors.append("charge behind cover"); break
			g.map_boxes.erase(cover)
			print("FIRE blocked precharge ",not g.BossFire.planted(boss))
			continue
		var started:=false
		for i in 5:
			g.process_wave(1./60.)
			if boss.get_meta(&"boss_fire_phase",&"idle")==&"charge":
				started=true
				break
		if not started:
			errors.append(mode+": no charge")
			break
		if mode=="flinch":
			g.hit_wave_enemy(boss,boss.position+Vector3.UP,1)
			g.process_wave(1./60.)
			if g.BossFire.planted(boss) or boss.has_meta(&"boss_fire_fx") or boss.has_meta(&"boss_fire_ball"): errors.append("flinch did not cancel")
			for i in 60: g.process_wave(1./60.)
			if g.health!=100 or boss.has_meta(&"boss_fire_ball"): errors.append("interrupted cast landed")
			print("FIRE flinch cancelled, hp=",g.health)
			continue
		var start_pose:Array[Quaternion]=[]
		for i in rig.get_bone_count(): start_pose.append(rig.get_bone_pose_rotation(i))
		var locked:Vector3=boss.get_meta(&"boss_fire_target")
		var moved:=false
		var frames:=0
		var fx:Node3D=boss.get_meta(&"boss_fire_fx")
		if not fx.is_visible_in_tree() or fx.find_children("*","MeshInstance3D",true,false).is_empty(): errors.append(mode+": missing telegraph")
		for i in 70:
			if i==15 and mode=="dodge": player.position.z+=4.
			g.process_wave(1./60.)
			frames+=1
			if i==30:
				for j in rig.get_bone_count():
					if start_pose[j].angle_to(rig.get_bone_pose_rotation(j))>.05: moved=true
			if boss.has_meta(&"boss_fire_ball"): break
			if boss.get_meta(&"boss_fire_target",locked)!=locked: errors.append(mode+": retarget")
		if not boss.has_meta(&"boss_fire_ball") or frames<54 or not moved:
			errors.append(mode+": release/pose/timing "+str([frames,moved]))
			break
		var ball:Node3D=boss.get_meta(&"boss_fire_ball")
		if not ball.visible or ball.find_children("*","MeshInstance3D",true,false).is_empty() or ball.global_position.direction_to(locked).dot(ball.get_meta(&"direction"))<.999: errors.append(mode+": projectile")
		# Insert a solid only after release; otherwise LOS should prevent charging.
		var obstruction:=AABB(Vector3(23,-1,133),Vector3(1,7,4))
		if mode=="wall": g.map_boxes.append(obstruction)
		if mode=="upstairs":
			player.position=g.tower_lift.STREET
			if not g.tower_lift.request(): errors.append("lift request")
			g._process(1./60.)
			for i in 60: await process_frame
			if not g.at_tower_landing(): errors.append("lift arrival")
		if mode=="reset":
			g.resetting_run=true
			g._process(1./60.)
		if mode=="death": g.hit_wave_enemy(boss,boss.position+Vector3.UP,99)
		for i in 175:
			g.process_wave(1./60.)
			if boss.has_meta(&"boss_fire_ball") and boss.get_meta(&"boss_fire_ball")!=ball: errors.append(mode+": duplicate"); break
		if mode=="wall": g.map_boxes.erase(obstruction)
		if mode=="upstairs":
			if not g.tower_lift.request(): errors.append("return request")
			for i in 60: await process_frame
		if mode=="reset": g.resetting_run=false
		var result:String=boss.get_meta(&"boss_fire_result","")
		var expected_hp:=86 if mode=="hit" else 100
		var expected_armor:=6 if mode=="armor" else 0
		if g.health!=expected_hp or g.armor_points!=expected_armor or boss.has_meta(&"boss_fire_ball") or boss.get_instance_id()!=id: errors.append(mode+": damage/cleanup")
		if mode=="wall" and result!="wall": errors.append("no wall intercept")
		print("FIRE ",mode," hp=",g.health," armor=",g.armor_points," frames=",frames," joint=",moved," result=",result)
	print("R11 FIRE ",errors)
	quit(0 if errors.is_empty() else 1)
