extends SceneTree
const GroundEntry=preload("res://zombie_ground_entry.gd")
func _initialize()->void:
	call_deferred("run")

func run()->void:
	var g:Node3D=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.wave=6
	var pool:MultiMeshInstance3D=g.d1_floor_marks
	pool.set_process(false)
	g.spawn_wave_actor("runner",Vector3(0,0,19),0)
	var a:Node3D=g.wave_actors.back()
	for i in 60:
		GroundEntry.step(a,1.0/60.0)
	var cash:int=g.money
	g.hit_wave_enemy(a,a.position+Vector3.UP,3,Vector3.FORWARD,"",&"grenade")
	var okay:bool=a.get_meta("kind")=="crawler" and a.get_meta("hp")==2 and g.money==cash
	for i in 30:
		g.animate_wave_visual(a,"crawler",0.0,-1.0,0.0,1.0/60.0)
	okay=okay and pool.trail_count==0
	for i in 19:
		a.position.z+=0.07
		g.animate_wave_visual(a,"crawler",1.0,-1.0,0.0,1.0/60.0)
	okay=okay and pool.trail_count==2 and pool.slots[0].source_id==a.get_instance_id()
	var spacing:float=Vector3(pool.slots[0].origin).distance_to(Vector3(pool.slots[1].origin))
	okay=okay and absf(spacing-0.60)<0.01
	for i in 19:
		g.animate_wave_visual(a,"crawler",0.0,0.20,0.0,1.0/60.0)
	okay=okay and pool.trail_count==2 and g.money==cash
	okay=okay and pool.add_death(Vector3(1,0,20))
	pool._process(7.0)
	var halfway:float=pool.slots[0].opacity
	okay=okay and is_equal_approx(halfway,0.5) and pool.slots[20].opacity==1.0
	pool._process(3.01)
	okay=okay and pool.trail_count==0 and pool.death_count==1 and float(pool.slots[20].opacity)<1.0
	pool._process(4.0)
	okay=okay and pool.death_count==0
	for i in range(24):
		pool._place(Vector3(0,0,21),0.0,&"trail")
		pool.add_death(Vector3(1,0,21))
	okay=okay and pool.trail_count==20 and pool.death_count==12 and pool.multimesh.instance_count==32
	print("D1 FLOOR MARKS ",okay," spacing=",spacing," fade=",halfway," cap=",pool.trail_count,"/",pool.death_count)
	g.queue_free()
	await process_frame
	await process_frame
	quit(0 if okay else 1)
