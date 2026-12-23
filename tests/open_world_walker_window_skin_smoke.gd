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
	var window: Node3D = g.d1_boarded_entry
	if not window:
		print("ENTRY FAIL no D1 window")
		quit(1)
		return
	var normal_wall: Vector3 = g.constrain_move(Vector3(-3.9,0,9.55),Vector3(-3.9,0,8.4))
	var actor: Node3D = window.actor
	frames = 0
	while not is_instance_valid(actor) and frames < 120:
		await process_frame
		frames += 1
		actor=window.actor
	if not is_instance_valid(actor):
		print("ENTRY FAIL no ordinary opener route; wave=",g.wave," live=",g.wave_actors.size()," site=",window.START," site_clear=",g.horde_site_clear(window.START))
		quit(1)
		return
	if not actor.has_meta("walker_rig"):
		print("FAIL no weighted window rig")
		quit(1)
		return
	var rig:Skeleton3D=actor.get_meta("walker_rig")
	var skin:Node3D=actor.get_meta("walker_mesh")
	var joints:=["UpperArm.L","UpperArm.R","LowerLeg.L","LowerLeg.R"]
	var aliases:Dictionary=actor.get_meta("walker_bone_aliases",{})
	for key in joints:
		if rig.find_bone(aliases.get(key,key))<0:
			print("FAIL missing approved limb ",key);quit(1);return
	var initial:Dictionary={}
	var shifts:=[0.,0.,0.,0.]
	var neutral:Array=[]
	var samples:=0
	var intact:=true
	var starting_board_count: int = window.boards
	var start: Vector3 = actor.position
	var started_wave: int = g.wave
	var crossed_before_clear := false
	var climbed := false
	var last_board: int = window.boards
	var tears := 0
	var routed_attack := false
	g.player.position = Vector3(-2.5,0,4.0)
	frames = 0
	while window.actor == actor and frames < 520:
		await process_frame
		frames += 1
		intact=intact and skin.is_visible_in_tree() and actor.get_meta("walker_rig")==rig
		if window.actor==actor and actor.get_meta("d1_window_crossing",false):
			samples+=1
			if rig.has_meta("window_neutral"): neutral=rig.get_meta("window_neutral")
			for j in joints.size():
				var q:=rig.get_bone_pose_rotation(rig.find_bone(aliases.get(joints[j],joints[j])))
				if not initial.has(j): initial[j]=q
				shifts[j]=maxf(shifts[j],q.angle_to(initial[j]))
		crossed_before_clear = crossed_before_clear or (actor.position.z < window.CENTER.z and window.boards > 0)
		routed_attack = routed_attack or (window.actor == actor and float(actor.get_meta("attack")) >= 0.0)
		climbed = climbed or actor.position.y > 0.20
		if window.boards != last_board:
			tears += last_board - window.boards
			last_board = window.boards
	var neutral_ok:=neutral.size()==rig.get_bone_count()
	for i in neutral.size(): neutral_ok=neutral_ok and absf(rig.get_bone_pose_rotation(i).dot(neutral[i]))>.999999
	var ending_position: Vector3 = actor.position
	var side_ok: bool = ending_position.z < window.CENTER.z and start.z > window.CENTER.z
	var same_wave: bool = g.wave == started_wave and g.wave_actors.count(actor) == 1 and not routed_attack
	var open_wall: Vector3 = g.constrain_move(Vector3(-3.9,0,9.55),Vector3(-3.9,0,8.4))
	g.player.position = Vector3(-3.9,0,8.0)
	var money: int = g.money
	var paid_ok: bool = window.try_repair()
	var second_try: bool = window.try_repair()
	for i in 100:
		await process_frame
	var nail_ok: bool = g.money == money + 10 and window.boards==1 and window.nail_cue_count==4 and not second_try
	g.player.position=Vector3(5,0,16)
	var prior:Array=g.drops.duplicate()
	var before_cash:int=g.money
	var before_kills:int=g.enemies_downed
	g.hit_wave_enemy(actor,actor.position,10000)
	g.hit_wave_enemy(actor,actor.position,10000)
	for tick in 85: await process_frame
	var coins:Array=g.drops.filter(func(item):return not prior.has(item) and item.has_meta("value"))
	var one_kill:bool=coins.is_empty() and g.money==before_cash+10 and g.enemies_downed==before_kills+1
	print("weighted frames=",samples," limbs=",shifts," one kill=",one_kill," intact=",intact)
	var advanced := false
	for i in 1000: # Allow the ten-second open-world intermission.
		if g.wave != started_wave:
			advanced = g.wave == started_wave + 1
			break
		for e in g.wave_actors.duplicate():
			g.hit_wave_enemy(e,e.position,10000)
		await process_frame
	var ok: bool = neutral_ok and one_kill and intact and samples==49 and shifts.min()>.08 and advanced and starting_board_count == 3 and tears == 3 and not crossed_before_clear and climbed and side_ok and same_wave and normal_wall.z > window.CENTER.z and open_wall.z > window.CENTER.z and paid_ok and nail_ok
	print("ENTRY start=",start," end=",ending_position," frames=",frames," boards=", starting_board_count," torn=",tears," crossed_early=",crossed_before_clear," climbed=",climbed," same_wave=",same_wave," player_wall=",open_wall," paid=",paid_ok," nails=",nail_ok," next_round=",advanced," pass=",ok)
	quit(0 if ok else 1)
