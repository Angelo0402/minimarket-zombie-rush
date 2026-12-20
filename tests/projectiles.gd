extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var g = (load("res://main.tscn") as PackedScene).instantiate()
	g.wave_mode=false
	root.add_child(g)
	g.set_process(false)
	await process_frame
	var center:Vector2=g.get_viewport().get_visible_rect().size*0.5
	g.enemy.position=g.camera.project_position(center,7.4)-Vector3.UP
	var target:Node3D=g.enemy
	var block:Dictionary=g.nearest_contact(Vector3(3,1,10),Vector3(3,1,8))
	var opening:Dictionary=g.nearest_contact(Vector3(0,1,10),Vector3(0,1,8))
	var ok:bool=block.kind==1 and opening.kind==0
	g.fire()
	ok=ok and g.hits==0 and g.shots_in_flight.size()==1 and g.pistol_ammo==11
	var initial:Vector3=g.shots_in_flight[0].node.position
	g.advance_shots(0.07)
	ok=ok and g.hits==0 and initial.distance_to(g.shots_in_flight[0].node.position)>1.0
	g.advance_shots(0.35)
	ok=ok and g.hits==1 and g.enemy_recoil>0.0
	g.rifle_ammo=1
	g.equip(true)
	g.fire_cd=0
	g.fire()
	ok=ok and not g.using_rifle and g.pistol_ammo==11 and g.shots_in_flight.size()==1 and g.shots_in_flight[0].damage==2
	g.advance_shots(0.35)
	ok=ok and not is_instance_valid(g.enemy) and is_instance_valid(target) and not is_instance_valid(g.coin)
	await create_timer(0.53).timeout
	ok=ok and is_instance_valid(target) and target.rotation.x < -1.4 and is_instance_valid(g.coin)
	if is_instance_valid(g.coin):
		g.player.position=g.coin.position
		g._process(0.01)
	ok=ok and g.money==10 and g.wave==2 and is_instance_valid(g.enemy)
	print("PASS: visible motion before damage, wall/door, pistol hit reaction, rifle fallback, persistent corpse, coin and next wave" if ok else "FAIL: projectile or zombie test")
	quit(0 if ok else 1)
