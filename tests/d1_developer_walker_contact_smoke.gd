extends SceneTree
const Threat:=preload("res://coop/developer_d1_walker_threat.gd")
const Timeline:=preload("res://zombie_attack_timeline.gd")
const Ground:=preload("res://zombie_ground_entry.gd")
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var g:Node3D=load("res://main.tscn").instantiate()
	assert(g.configure_developer_entry("hero_a",0))
	root.add_child(g)
	g.spawn_wave_actor("walker",Vector3(-3.9,0,9.7),0)
	var zombie:Node3D=g.wave_actors.back()
	for i in 60:
		Ground.step(zombie,1.0/60.0)
	var lives:Dictionary={1:{"hp":100},2:{"hp":100}}
	zombie.position=Vector3(-3.9,0,9.70)
	var covered:Dictionary={1:{"position":Vector3(-3.9,0,8.65)},2:{"position":Vector3(4,0,14)}}
	var okay:=not Threat.contact_clear(g,zombie.position,covered[1].position)
	Timeline.begin(zombie)
	zombie.set_meta(&"wave_threat_attack_peer",1)
	var blocked:=Threat.step(g,zombie,0.487,covered,lives)
	okay=okay and blocked==0 and bool(zombie.get_meta("attack_contact_consumed"))
	zombie.position=Vector3(0,0,19)
	var clear:Dictionary={1:{"position":Vector3(-0.38,0,19.31)},2:{"position":Vector3(0.22,0,19.31)}}
	okay=okay and Threat.nearest_peer(g,zombie.position,clear,lives)==2
	Timeline.begin(zombie)
	zombie.set_meta(&"wave_threat_attack_peer",2)
	var early:=Threat.step(g,zombie,0.486,clear,lives)
	var exact:=Threat.step(g,zombie,0.001,clear,lives)
	var repeated:=Threat.step(g,zombie,0.03,clear,lives)
	okay=okay and early==0 and exact==2 and repeated==0 and g.money==0 and g.health==100 and g.tick==0.0
	lives[2].hp=0
	okay=okay and Threat.nearest_peer(g,zombie.position,clear,lives)==1
	print("D1 WALKER CONTACT ",okay," cover=",blocked," pre=",early," exact=",exact," duplicate=",repeated)
	g.queue_free()
	await process_frame
	await process_frame
	quit(0 if okay else 1)
