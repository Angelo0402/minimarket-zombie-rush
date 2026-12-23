extends SceneTree
## Actual Title -> Play. Only wave counter, spawn timing and lethal damage are staged.
const Rules:=preload("res://levels/d1_open_world_rounds.gd")
var g
var errors:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
	if not ok:
		errors.append(label)
		push_error(label)
func flush_falls()->void:
	for i in 70:await process_frame
func spawn(kind:String)->Node3D:
	g.spawn_wave_actor(kind,Vector3(-2.,0,101),0)
	return g.wave_actors.back()
func clear_actors()->void:
	for a in g.wave_actors:a.queue_free()
	g.wave_actors.clear()
	g.wave_queue.clear()
func kill_once(a:Node3D,credit:int)->void:
	var cash:int=g.money
	var downs:int=g.enemies_downed
	g.hit_wave_enemy(a,a.position,9999)
	check(g.money==cash+credit and g.enemies_downed==downs+1,"instant credit "+str(credit))
	g.hit_wave_enemy(a,a.position,9999)
	check(g.money==cash+credit and g.enemies_downed==downs+1,"no duplicate credit")
func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	while g.intro_playing:await process_frame
	check(g.is_open_world_run(),"real Play entry")
	g.set_process(false)
	clear_actors()
	var win:=0
	for ticket in range(1,10001):win+=int(Rules.ammo_ticket(ticket))
	check(win==500 and not Rules.ammo_ticket(0) and not Rules.ammo_ticket(10001),"ticket domain")
	# Verify the RNG used by actual kills, not a Bernoulli approximation.
	var probe:=RandomNumberGenerator.new()
	var lucky:=-1
	for s in 10000:
		probe.seed=s
		if Rules.ammo_ticket(probe.randi_range(1,10000)):
			lucky=s
			break
	check(lucky>=0,"locate winning seed")
	g.wave=1
	g.world_ammo_rng.seed=lucky
	var cash:int=g.money
	kill_once(spawn("walker"),10)
	g.world_ammo_rng.seed=lucky
	kill_once(spawn("brute"),25)
	await flush_falls()
	check(g.money==cash+35 and g.drops.is_empty(),"no delayed wallet or floor coins")
	check(g.ammo_drops.size()==1 and g.world_ammo_round==1,"one ordinary crate despite two winning kills")
	g.wave=2
	g.world_ammo_rng.seed=lucky
	kill_once(spawn("runner"),10)
	await flush_falls()
	check(g.ammo_drops.size()==2 and g.world_ammo_round==2,"ordinary quota reopens next round")
	g.spawn_ammo_drop(Vector3(2,0,103))
	g.wave=3
	g.world_ammo_rng.seed=lucky
	kill_once(spawn("walker"),10)
	await flush_falls()
	check(g.ammo_drops.size()==3 and g.world_ammo_round!=3,"three active crates cap")
	for n in range(1,11):
		for hp in [2,3,8]:check(Rules.health(hp,n)==hp,"base hp round "+str(n))
	for n in [1,10,11,20,100]:
		g.wave=n
		for kind in ["walker","runner","brute"]:
			var base:int={"walker":3,"runner":2,"brute":8}[kind]
			var speed:float={"walker":1.24,"runner":2.52,"brute":.87}[kind]
			var expected:=ceili(base*(100+8*maxi(0,n-10))/100.)
			var a:=spawn(kind)
			check(Rules.health(base,n)==expected and a.get_meta("hp")==expected and is_equal_approx(a.get_meta("speed"),speed),"spawn HP/speed %s R%d"%[kind,n])
			g.wave_actors.erase(a)
			a.queue_free()
	g.player.position=Vector3(0,0,101)
	g.camera.look_at_from_position(Vector3(0,2.5,101),Vector3(0,1,111),Vector3.UP)
	g.wave=11
	g.start_wave()
	for i in 600:
		g.update_horde(1./60.)
		if g.wave_actors.size()>=2:break
	var bosses:Dictionary={}
	for a in g.wave_actors:
		if a.get_meta("street_boss",false):bosses[a.name]=a.get_meta("hp")
	check(bosses.get("StreetBoss")==28 and bosses.get("StreetCustodian")==28,"two real R11 bosses retain 28HP")
	for n in [5,10,15]:
		clear_actors()
		for item in g.ammo_drops:item.queue_free()
		g.ammo_drops.clear()
		g.wave=n
		g.start_wave()
		var defeated:=0
		for i in 6000:
			g.update_horde(.1)
			for a in g.wave_actors.duplicate():
				check(a.get_meta("firehound",false) and a.get_meta("hp")==g.DOG_HP[n],"scheduled dog HP")
				g.hit_wave_enemy(a,a.position,9999)
				defeated+=1
			if g.wave_queue.is_empty() and g.wave_actors.is_empty():break
		await flush_falls()
		check(defeated==g.DOG_COUNTS[n] and g.ammo_drops.size()==1 and g.ammo_drops[0].get_meta("firehound_max_ammo",false),"gold dog finale R"+str(n))
	print("TITLE PLAY ECONOMY winners=",win," bosses=",bosses," errors=",errors)
	quit(0 if errors.is_empty() else 1)
