extends SceneTree
const Wave:=preload("res://coop/developer_d1_wave_visual.gd")
const Shot:=preload("res://coop/developer_d1_shot.gd")
func _initialize()->void:
	call_deferred("run")

func run()->void:
	var game:Node3D=load("res://main.tscn").instantiate()
	assert(game.configure_developer_entry("hero_a",0))
	root.add_child(game)
	var okay:=Wave.start_host(game)
	var roles:=Wave.gather(game,{},true)
	var outdoors:=Vector3(0.56,0,16.1)
	var first:=Shot.resolve(game,outdoors,-0.70,0.23)
	okay=okay and int(first.kind)!=2
	for i in 80:
		Wave.advance_host(game,1.0/60.0)
	var protected:=Shot.resolve(game,Vector3(-3.9,0,8.15),PI,0.12)
	var endpoint:Vector3=protected.to
	okay=okay and int(protected.kind)!=2 and endpoint.z<9.03 and endpoint.z>8.60
	var attack:=Shot.resolve(game,outdoors,-0.70,0.23)
	var actor:=attack.actor as Node3D
	okay=okay and attack.kind==2 and is_instance_valid(actor) and actor.get_meta(&"wave_visual_id",0)==2
	if actor!=null:
		okay=okay and Shot.apply_walker_hit(game,actor)==2
		okay=okay and Shot.apply_walker_hit(game,actor)==1
		okay=okay and Shot.apply_walker_hit(game,actor)==0
		okay=okay and Shot.apply_walker_hit(game,actor)==-1
	okay=okay and game.wave==1 and game.money==0 and game.health==100 and game.tick==0.0 and game.drops.is_empty() and game.ammo_drops.is_empty() and game.shots_in_flight.is_empty()
	print("D1 HELD TEST HANDGUN ",okay," masked entry kind=",first.kind," cover=",protected.kind," at=",endpoint," first_rows=",roles.size())
	game.queue_free()
	await process_frame
	await process_frame
	quit(0 if okay else 1)
