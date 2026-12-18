extends SceneTree
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var g:Node=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	g.set_process(false)
	await process_frame
	var enemy:Node3D=g.wave_actors[0]
	g.hit_wave_enemy(enemy,enemy.position+Vector3.UP,999)
	await create_timer(0.55).timeout
	var exists:bool=is_instance_valid(g.speed_pickup) and g.speed_reward_dropped and g.speed_boost_left==0.0
	g.player.position=g.speed_pickup.position
	g.update_speed_boost(0.016)
	var picked:bool=not is_instance_valid(g.speed_pickup) and g.speed_label.visible and g.movement_speed()>5.0
	g.update_speed_boost(6.5)
	var still:bool=g.speed_boost_left>0.0
	g.update_speed_boost(0.6)
	var faded:bool=is_equal_approx(g.movement_speed(),3.75) and not g.speed_label.visible
	var ok:=exists and picked and still and faded
	print("SPEED PICKUP ", [exists,picked,still,faded,ok])
	quit(0 if ok else 1)
