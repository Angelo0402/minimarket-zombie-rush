extends SceneTree
var g
var cases:Dictionary={}
func _initialize()->void: call_deferred("run")
func fixture(kind:String,hz:int,shielded:bool)->Dictionary:
	for old in g.wave_actors.duplicate():
		old.queue_free()
	g.wave_actors.clear()
	g.wave_queue.clear()
	g.wave_delay=-1
	g.horde_delay=1000
	g.wave_cleared=false
	g.health=100
	g.groan_cd=100
	g.player.position=Vector3(0,0,14)
	g.spawn_wave_actor(kind,Vector3(0,0,13.30),0)
	var a:Node3D=g.wave_actors.back()
	a.set_meta("swing",0.0)
	var dt:=1.0/float(hz)
	g.process_wave(dt)
	var pose0:String=a.get_meta("combat_pose","")
	var obstacle:=AABB(Vector3(-0.4,0,13.62),Vector3(0.8,1.5,0.09))
	if shielded:
		g.map_boxes.append(obstacle)
	var hp:int=g.health
	var contacts:=0
	var states:Array[String]=[]
	var hit_t:=0.0
	var first_pose:=""
	for n in range(150):
		g.process_wave(dt)
		var pose:String=a.get_meta("combat_pose","")
		if states.is_empty() or states.back()!=pose:
			states.append(pose)
		if g.health<hp:
			contacts+=1
			hp=g.health
			hit_t=(n+1)*dt
			first_pose=pose
		if float(a.get_meta("attack"))<0.0:
			break
	if shielded:
		g.map_boxes.erase(obstacle)
	var spec:Dictionary={"walker":[0.487,12],"runner":[0.341,8],"brute":[0.744,23]}
	var timing:Array=spec[kind]
	var good_contact:bool=(contacts==0 and hp==100) if shielded else (contacts==1 and hp==100-timing[1] and first_pose=="active" and hit_t>=timing[0]-0.00001 and hit_t<=timing[0]+dt+0.00001)
	return {"pass":pose0=="windup" and states.has("active") and states.has("recovery") and good_contact,"states":states,"contact_count":contacts,"t":hit_t,"health":hp}
func run()->void:
	change_scene_to_file("res://levels/night_district.tscn")
	await scene_changed
	g=current_scene
	g.set_process(false)
	for kind:String in ["walker","runner","brute"]:
		for hz:int in [30,60,120]:
			for shielded:bool in [false,true]:
				cases["%s:%d:%s"%[kind,hz,shielded]]=fixture(kind,hz,shielded)
	var pass_count:=0
	for value in cases.values():
		if value.pass: pass_count+=1
	print("CONTACT_QA ",pass_count,"/",cases.size()," ",JSON.stringify(cases))
	quit(0 if pass_count==cases.size() else 1)
