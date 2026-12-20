extends SceneTree

func _initialize()->void:
	call_deferred("run")

func key_e()->void:
	var e:=InputEventKey.new()
	e.physical_keycode=KEY_E
	e.pressed=true
	root.push_input(e,true)

func tap(index:int,point:Vector2,pressed:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.index=index
	e.position=point
	e.pressed=pressed
	root.push_input(e,true)

func scene()->Node3D:
	var g:Node3D=load("res://main.tscn").instantiate()
	g.district=1
	g.wave_mode=true
	root.add_child(g)
	g.intro_playing=false
	g.set_process(false)
	return g

func run()->void:
	var g:=scene()
	var w:Node3D=g.wall_weapon
	assert(w.name==&"WallSMGRack" and w.mount.name==&"WallSMGModel")
	assert(w.mount.find_children("*","MeshInstance3D",true,false).size()>5)
	assert(w.find_children("*","Label3D",true,false).is_empty())
	g.player.position=Vector3(3.9,0,8.4)
	g.money=80
	assert(not w.in_range())
	key_e()
	assert(g.money==80 and not g.upgrades.has("smg"))
	g.player.position=Vector3(3.9,0,10.65)
	assert(w.in_range())
	g.money=29
	key_e()
	assert(g.money==29 and not g.upgrades.has("smg"))
	g.money=80
	key_e()
	assert(g.money==50 and g.special_weapon=="smg" and g.special_ammo.smg==20)
	g.special_ammo.smg=13
	key_e()
	assert(g.money==50 and g.special_ammo.smg==13)
	var held:Node3D=g.special_meshes.smg
	assert(held.visible and held.get_parent().name==&"Visual_Hand_R")
	g.yaw=PI
	g.move_camera()
	g.fire()
	assert(g.special_ammo.smg==12 and g.shots_in_flight.back().mode=="smg" and g.hero_shot_recoil.weight()>0.0)
	g.queue_free()
	await process_frame
	var touch_game:=scene()
	touch_game.player.position=Vector3(3.9,0,10.65)
	touch_game.money=50
	await process_frame
	var button:Button=touch_game.wall_weapon.near_button
	assert(button.visible)
	var spot:=button.get_global_rect().get_center()
	tap(7,spot,true)
	tap(7,spot,false)
	assert(touch_game.money==20 and touch_game.special_weapon=="smg" and touch_game.special_ammo.smg==20)
	assert(touch_game.touch_id<0 and touch_game.shoot_touch<0 and touch_game.look_id<0)
	tap(7,spot,true)
	tap(7,spot,false)
	assert(touch_game.money==20 and touch_game.special_ammo.smg==20)
	print("WALL SMG PASS: rack, front LOS, one normal purchase, equip/muzzle and touch no duplicate")
	quit()
