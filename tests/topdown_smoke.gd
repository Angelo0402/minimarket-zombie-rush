extends SceneTree
var g:Node
var l:Vector2
var r:Vector2

func _initialize()->void:
	call_deferred("run")

func touch(index:int,where:Vector2,down:bool,cancel:bool=false)->void:
	var ev:=InputEventScreenTouch.new()
	ev.position=where
	ev.index=index
	ev.pressed=down
	ev.canceled=cancel
	root.push_input(ev,true)

func drag(index:int,where:Vector2)->void:
	var ev:=InputEventScreenDrag.new()
	ev.position=where
	ev.index=index
	root.push_input(ev,true)

func ticks(n:int)->void:
	for i in range(n):
		g._process(1.0/60.0)

func run()->void:
	var scene:PackedScene=load("res://menu/title.tscn")
	var title:Node=scene.instantiate()
	root.add_child(title)
	current_scene=title
	await process_frame
	title.play.pressed.emit()
	for i in range(90):
		await process_frame
		if is_instance_valid(current_scene) and current_scene.has_method("top_heading"):
			g=current_scene
			break
	if not is_instance_valid(g):
		push_error("Title did not open game.")
		quit(1)
		return
	g.set_process(false)
	var cinematic:bool=g.intro_playing and g.camera.projection==Camera3D.PROJECTION_PERSPECTIVE and not g.ui.visible
	var at_start:Vector3=g.player.position
	g.opening.finish()
	var cinematic_cut:bool=not g.intro_playing and g.ui.visible and g.player.position.is_equal_approx(at_start) and g.camera.projection==Camera3D.PROJECTION_ORTHOGONAL
	var v:=root.get_visible_rect().size
	l=v*Vector2(0.20,0.66)
	r=v*Vector2(0.70,0.60)
	var start:Vector3=g.player.position
	var cam_basis:Basis=g.camera.global_basis
	var mode:bool=g.top_down and g.camera.projection==Camera3D.PROJECTION_ORTHOGONAL and not g.intro_playing and not g.reticle.visible
	var ammo:int=g.pistol_ammo
	touch(0,l,true)
	touch(1,r,true)
	ticks(1)
	var tap:bool=g.pistol_ammo==ammo and g.yaw==0.0
	drag(0,l+Vector2(0,70))
	drag(1,r+Vector2(44,0))
	ticks(7)
	var move:bool=g.player.position.z>start.z+0.1 and is_equal_approx(g.player.position.x,start.x) and g.top_heading().dot(Vector3.RIGHT)>0.995
	var aim_only:bool=g.pistol_ammo==ammo and not g.top_controls.engaged and g.camera.global_basis.is_equal_approx(cam_basis)
	drag(1,r+Vector2(0,-43))
	drag(1,r+Vector2(0,0))
	drag(1,r+Vector2(-43,0))
	ticks(1)
	var cross:bool=g.pistol_ammo==ammo and g.top_heading().dot(Vector3.LEFT)>0.995
	drag(1,r+Vector2(75,0))
	ticks(1)
	var shot:bool=g.pistol_ammo==ammo-1 and g.shots_in_flight.size()==1 and g.shots_in_flight[-1].velocity.normalized().dot(Vector3.RIGHT)>0.995
	touch(1,r,false,true)
	ticks(21)
	var cancel:bool=g.pistol_ammo==ammo-1 and g.look_id<0 and not g.top_controls.engaged and g.touch_id==0
	touch(1,r,true)
	drag(1,r+Vector2(-71,0))
	ticks(1)
	drag(1,r+Vector2(-45,0))
	ticks(21)
	var in_ring:bool=g.pistol_ammo==ammo-2 and not g.top_controls.engaged
	touch(1,r,false)
	var button:Vector2=g.fire_button_center()
	touch(2,button,true)
	touch(2,button,false)
	ticks(1)
	var explicit:bool=g.pistol_ammo==ammo-3
	touch(0,l,false)
	var reset:bool=g.stick==Vector2.ZERO and g.touch_id<0
	g.player.position=Vector3(2.1,0,10.9)
	g.yaw=0.0
	g.move_camera()
	var pos:Vector3=g.camera.global_position
	var camera_clear:bool=true
	for box in g.map_boxes:
		camera_clear=camera_clear and not box.grow(g.CAMERA_CLEARANCE).has_point(pos)
	var before_cover:int=g.shots_in_flight.size()
	g.fire_cd=0.0
	g.fire()
	var wall_start:bool=g.shots_in_flight.size()==before_cover+1
	g.advance_shots(0.15)
	var wall:bool=wall_start and g.shots_in_flight.size()<=before_cover
	g.player.position=Vector3(0,0,16.4)
	g.fire_cd=0.0
	g.spawn_wave_actor("walker",Vector3(2.85,0,16.83),0)
	var victim:Node3D=g.wave_actors.back()
	var hp:int=victim.get_meta("hp")
	touch(1,r,true)
	drag(1,r+Vector2(75,0))
	ticks(1)
	g.advance_shots(0.19)
	var real_damage:bool=int(victim.get_meta("hp"))<hp
	touch(1,r,false,true)
	touch(0,l,true)
	drag(0,l+Vector2(52,0))
	touch(1,r,true)
	drag(1,r+Vector2(75,0))
	var before_switch:int=g.pistol_ammo
	paused=true
	g.set_camera_mode(false)
	var shoulder:bool=g.camera.projection==Camera3D.PROJECTION_PERSPECTIVE and g.reticle.visible and g.look_id<0 and g.touch_id<0 and g.stick==Vector2.ZERO and not g.top_controls.engaged
	g.set_camera_mode(true)
	paused=false
	drag(1,r+Vector2(75,0))
	ticks(20)
	var safe_switch:bool=g.pistol_ammo==before_switch and g.camera.projection==Camera3D.PROJECTION_ORTHOGONAL and not g.reticle.visible
	var districts:=true
	for path in ["service_lot","frozen_depot","boiler_tunnels"]:
		var area:Node=load("res://levels/%s.tscn" % path).instantiate()
		root.add_child(area)
		area.set_process(false)
		districts=districts and area.top_down and area.camera.projection==Camera3D.PROJECTION_ORTHOGONAL
		var protected:bool=true
		for volume in area.map_boxes:
			protected=protected and not volume.has_point(area.camera.global_position)
		districts=districts and protected
		area.set_camera_mode(false)
		districts=districts and not area.top_down and area.camera.projection==Camera3D.PROJECTION_PERSPECTIVE and area.reticle.visible
		area.free()
	var out:= [mode,tap,move,aim_only,cross,shot,cancel,in_ring,explicit,reset,camera_clear,wall,real_damage,cinematic,cinematic_cut,shoulder,safe_switch,districts]
	print("TOP_DOWN ",out)
	quit(0 if not out.has(false) else 1)
