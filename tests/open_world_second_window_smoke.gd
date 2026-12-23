extends SceneTree
## Actual Title -> Play, live director reservations, per-actor motion, and repair
## control. Only the spawn clock and time steps are accelerated for determinism.
var errors:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(b:bool,why:String)->void:
	if not b:errors.append(why)
func frames(n:int)->void:
	for i in n:await process_frame
func finish()->void:
	print("SECOND WINDOW ",errors)
	quit(0 if errors.is_empty() else 1)

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	while g.intro_playing:await process_frame
	if not g.has_method("d1_window_route_for_actor") or g.d1_windows.size()!=2:
		errors.append("missing independent stockroom window on Title→Play")
		return finish()
	g.set_process(false)
	var left=g.d1_windows[0]
	var right=g.d1_windows[1]
	var wave:int=g.wave
	check(left==g.d1_boarded_entry and right!=left and right.center_site.distance_to(Vector3(3.9,0,9.03))<.01,"window placement")
	var original=left.actor
	if not is_instance_valid(original):errors.append("no original opener");return finish()
	g.horde_delay=999.
	# Let the original scheduled walker really complete its own entrance first;
	# it must not be reassigned to the second window.
	for f in 650:
		if not is_instance_valid(left.actor):break
		g.process_wave(1./60.)
	check(not is_instance_valid(left.actor) and left.routed_wave==wave and left.boards==0 and right.boards==3,"independent first reservation/boards")
	var left_state=[left.boards,left.revision,left.nail_cue_count,left.cash_cue_count]
	var pending:Array=g.wave_queue.duplicate()
	if pending.is_empty() or pending[0]!="walker":errors.append("no real queued walker");return finish()
	g.player.position=Vector3(0,0,16)
	check(g.d1_choose_window("walker")==null,"street player should not reserve stockroom")
	g.player.position=Vector3(3.9,0,4.0)
	g.yaw=PI
	g.move_camera()
	var old_ids:Array=[]
	for a in g.wave_actors:old_ids.append(a.get_instance_id())
	g.horde_delay=0.
	for f in 15:
		g.update_horde(.5)
		if is_instance_valid(right.actor):break
	if not is_instance_valid(right.actor):
		errors.append("director failed to select stockroom; old="+str(old_ids.size())+" pending="+str(g.wave_queue))
		return finish()
	var walker:Node3D=right.actor
	check(walker!=original and not old_ids.has(walker.get_instance_id()) and g.d1_window_route_for_actor(walker)==right,"wrong actor ownership")
	check(walker.position.distance_to(right.start_site)<.02 and walker.position.z>right.center_site.z+1.5 and right.boards==3,"instant materialization inside or missing approach")
	check(g.wave_queue==pending.slice(1) and g.wave_actors.count(walker)==1,"duplicated/lost queue slot")
	var steps:Array[int]=[]
	var before:int=right.boards
	var lifted:=false
	var early:=false
	g.horde_delay=999.
	for f in 650:
		g.process_wave(1./60.)
		if right.boards!=before:
			steps.append(right.boards)
			before=right.boards
		if right.boards>0 and (right.crossing or walker.position.z<right.center_site.z):early=true
		if right.crossing and walker.position.y>.20:lifted=true
		if not is_instance_valid(right.actor):break
	check(steps==[2,1,0] and not early and lifted and walker.position.z<right.center_site.z and g.wave_actors.count(walker)==1 and g.wave==wave,"three sequential tears and same-actor climb: "+str(steps))
	g.player.position=right.center_site+Vector3(0,0,-1.)
	var money:int=g.money
	await frames(2)
	check(right.repair_button.is_visible_in_tree() and not left.repair_button.is_visible_in_tree(),"repair button ownership")
	right.repair_button.pressed.emit()
	check(not right.try_repair(),"duplicate repair request")
	var nails:int=right.nail_cue_count
	var last:=0
	for f in 580:
		await process_frame
		if right.boards!=last:
			check(right.boards==last+1 and right.nail_cue_count-nails==4*right.boards and g.money-money==10*right.boards,"per-board nails/pay")
			last=right.boards
		if last==5:break
	await frames(3)
	check(last==5 and g.money==money+50 and right.nail_cue_count==nails+20 and not right.try_repair(),"one press repairs 5, pays exactly once")
	var completed_nails:int=right.nail_cue_count
	right.tear_board()
	right.repair_button.pressed.emit()
	await frames(4)
	g.player.position=Vector3.ZERO
	await frames(110)
	check(right.boards==4 and g.money==money+50 and not right.repair_sequence and not right.busy,"cancelled repair must not award")
	check(left_state==[left.boards,left.revision,left.nail_cue_count,left.cash_cue_count],"left window changed")
	print("RIGHT_WINDOW tears=",steps," lift=",lifted," money=",g.money-money," nails=",nails,"→",completed_nails," cancelled_visual_cues=",right.nail_cue_count-completed_nails)
	# Restore the intentionally torn board, then repair the original window separately.
	g.player.position=right.center_site+Vector3(0,0,-1.)
	right.repair_button.pressed.emit()
	await frames(120)
	check(right.boards==5 and g.money==money+60,"right back to full")
	g.player.position=left.center_site+Vector3(0,0,-1.)
	left.repair_button.pressed.emit()
	await frames(550)
	check(left.boards==5 and right.boards==5 and g.money==money+110,"two independently full windows")
	# Clear the remainder of the genuine R1 queue. Cross into R2 with the
	# player inside the market, so both windows can reserve their new actor.
	g.player.position=Vector3(0,0,4.5)
	var ready:=false
	for f in 2100:
		for a in g.wave_actors.duplicate():g.hit_wave_enemy(a,a.position+Vector3.UP,999)
		if g.wave_delay>0:ready=true;break
		g.horde_delay=0
		g.process_wave(1./60.)
	if not ready:errors.append("R1 never naturally cleared");return finish()
	g.process_wave(g.wave_delay+.001)
	if g.wave!=wave+1:errors.append("R2 did not start");return finish()
	var windows:Array=[left,right]
	var traces:Array=[[5],[5]]
	var ids:Array[int]=[0,0]
	var crossed:Array[int]=[0,0]
	var climbed_full:Array[bool]=[false,false]
	var was_crossing:Array[bool]=[false,false]
	var prior:Array[Node3D]=[null,null]
	for f in 1500:
		for i in 2:
			var w=windows[i]
			if is_instance_valid(w.actor) and ids[i]==0:
				ids[i]=w.actor.get_instance_id()
				prior[i]=w.actor
				check(w.actor.position.z>w.center_site.z and w.boards==5,"did not observe outside/full first F"+str(i))
			if is_instance_valid(w.actor) and w.actor.get_instance_id()!=ids[i]:errors.append("route changed walker");return finish()
			if w.boards!=traces[i].back():traces[i].append(w.boards)
			var a:=prior[i]
			if is_instance_valid(a) and crossed[i]==0 and w.boards>0 and (w.crossing or a.position.z<w.center_site.z or a.has_meta(&"d1_window_crossing")):errors.append("crossed with boards remaining: "+str(i));return finish()
			if is_instance_valid(a) and w.crossing and a.position.y>.20:climbed_full[i]=true
			if was_crossing[i] and not w.crossing:
				check(is_instance_valid(a) and a.position.z<w.center_site.z and g.wave_actors.count(a)==1,"wrong actor reached interior")
				crossed[i]+=1
			was_crossing[i]=w.crossing
		if crossed==[1,1]:break
		g.health=100
		g.process_wave(1./60.)
	check(ids[0]!=0 and ids[1]!=0 and ids[0]!=ids[1] and traces==[[5,4,3,2,1,0],[5,4,3,2,1,0]] and crossed==[1,1] and climbed_full==[true,true],"full barriers: "+str([ids,traces,crossed,climbed_full]))
	print("R2 FULL_WINDOWS left/right=",traces," single crossings=",crossed," walker ids=",ids)
	finish()
