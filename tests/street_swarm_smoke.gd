extends SceneTree
const Formation=preload("res://levels/street_swarm.gd")

func _initialize()->void:
	call_deferred("run")

func clear_actors(g:Node3D)->void:
	for actor in g.wave_actors:
		actor.queue_free()
	g.wave_actors.clear()
	g.wave_queue.clear()

func spawn_reserve(g:Node3D,role:String)->Node3D:
	g.wave_queue.assign([role])
	g.horde_delay=0.1
	g.banner_left=0.0
	var before:int=g.wave_actors.size()
	g.update_horde(0.09)
	assert(g.wave_actors.size()==before)
	g.update_horde(0.02)
	if g.wave_actors.size()!=before+1:
		return null
	assert(g.wave_queue.is_empty() and is_equal_approx(g.horde_delay,g.HORDE_PACKET_DELAY))
	return g.wave_actors.back()

func route_reaches(g:Node3D,actor:Node3D,from_west:bool)->bool:
	var entered:bool=not from_west
	for i in range(1050):
		g.process_wave(1.0/60.0)
		if actor.position.x>-14.5:
			entered=true
		if actor.position.distance_to(g.player.position)<1.85:
			return entered
	print("ROUTE stopped actor=",actor.position," player=",g.player.position)
	return false

func route_trial(g:Node3D,place:Vector3,role:String,expected:Vector3,cue:String)->bool:
	clear_actors(g)
	g.player.position=place
	var add:=spawn_reserve(g,role)
	if not is_instance_valid(add):
		return false
	var pos:=add.position
	var ok:bool=pos.is_equal_approx(expected) and pos.distance_to(place)>=4.0 and g.banner.text==cue
	return route_reaches(g,add,role=="brute") and ok

func run()->void:
	var g=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	g.set_process(false)
	await process_frame
	var before:bool=not Formation.preferred_site(g,"runner").is_finite()
	g.wave=2
	var runner:=route_trial(g,Vector3(0,0,25),"runner",Formation.PARKING[0],"PARKING  •  RUNNER")
	g.wave=3
	var brute_front:=route_trial(g,Vector3(-10,0,14.7),"brute",Formation.SERVICE[0],"SERVICE LANE  •  BRUTE")
	var brute_back:=route_trial(g,Vector3(-10,0,28.2),"brute",Formation.SERVICE[1],"SERVICE LANE  •  BRUTE")
	clear_actors(g)
	g.player.position=Vector3(9.15,0,25.8)
	var fallback_expected:Vector3=g.horde_spawn_site()
	var fallback:=spawn_reserve(g,"runner")
	var camp:bool=is_instance_valid(fallback) and fallback.position.is_equal_approx(fallback_expected) and fallback.position.distance_to(g.player.position)>=4.0 and g.banner_left==0.0
	clear_actors(g)
	g.player.position=Vector3(-17,0,14.6)
	var other_gate:bool=Formation.preferred_site(g,"brute").is_equal_approx(Formation.SERVICE[1])
	var untouched:=true
	for district in [2,3,4]:
		g.district=district
		untouched=untouched and not Formation.preferred_site(g,"runner").is_finite() and not Formation.preferred_site(g,"brute").is_finite()
	print("STREET_SWARM wave1_untouched=",before," parking_runner=",runner," front_service_brute=",brute_front," back_service_brute=",brute_back," camping_fallback=",camp," opposite_gate=",other_gate," other_districts_untouched=",untouched)
	quit(0 if before and runner and brute_front and brute_back and camp and other_gate and untouched else 1)
