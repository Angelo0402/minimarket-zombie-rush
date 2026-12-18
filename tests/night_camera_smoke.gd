extends SceneTree

const Settings=preload("res://menu/control_settings.gd")
var angle_fixture:=false
var toggles:=true

var g:Node

func _initialize()->void:
	call_deferred("run")

func tap(index:int,where:Vector2,held:bool,cancel:=false)->void:
	var e:=InputEventScreenTouch.new()
	e.position=where
	e.index=index
	e.pressed=held
	e.canceled=cancel
	root.push_input(e,true)

func steer(index:int,where:Vector2)->void:
	var e:=InputEventScreenDrag.new()
	e.position=where
	e.index=index
	root.push_input(e,true)

func step(n:int)->void:
	for i in range(n):
		g._process(1.0/60)

func run()->void:
	angle_fixture=OS.get_cmdline_user_args().has("--lower-angle")
	Settings.save_value("top_down",true)
	Settings.save_value("night_low_angle",false)
	var scene:PackedScene=load("res://levels/night_district.tscn") if ResourceLoader.exists("res://levels/night_district.tscn") else load("res://levels/freight_yard.tscn")
	g=scene.instantiate()
	g.night_district=true
	root.add_child(g)
	current_scene=g
	g.set_process(false)
	await process_frame
	if angle_fixture:
		var old_tilt:=rad_to_deg(asin(g.camera.global_basis.z.y))
		g.pause_panel.open_settings()
		var ui:Node=g.pause_panel.settings_panel
		var available:bool=ui.night_angle.visible and g.top_down
		ui.night_angle.button_pressed=true
		await process_frame
		toggles=available and old_tilt>60.0 and g.night_low_angle and Settings.read_invert(Settings.read(),"night_low_angle")
	for arg:String in OS.get_cmdline_user_args():
		if arg.ends_with(".png"):
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(arg)
	var size:=root.get_visible_rect().size
	var l:=size*Vector2(0.20,0.64)
	var r:=size*Vector2(0.70,0.61)
	var start:Vector3=g.player.global_position
	var cam_basis:Basis=g.camera.global_basis
	var fixed:bool=g.camera.projection==Camera3D.PROJECTION_ORTHOGONAL and cam_basis.z.x>0.20 and (absf(rad_to_deg(asin(cam_basis.z.y))-48.0)<0.1 if angle_fixture else cam_basis.z.y>0.8)
	var hero_height:float=(g.camera.unproject_position(start+Vector3.UP*2.1)-g.camera.unproject_position(start)).length()/size.y
	# Right/up micro-aim independent of actual left movement, in diagonal camera.
	tap(0,l,true)
	tap(1,r,true)
	var motion:=Vector2(-38,-52)
	var aim_direction:=Vector2(44,-25)
	steer(0,l+motion)
	steer(1,r+aim_direction)
	var ammo:int=g.ammo
	step(9)
	var projected_delta:Vector2=g.camera.unproject_position(g.player.global_position)-g.camera.unproject_position(start)
	var move_screen:=not projected_delta.is_zero_approx() and projected_delta.normalized().dot(motion.normalized())>0.998
	var aim_vector:Vector2=g.camera.unproject_position(g.player.position+g.top_heading())-g.camera.unproject_position(g.player.position)
	var aim_screen:bool=g.ammo==ammo and aim_vector.normalized().dot(aim_direction.normalized())>0.998 and g.look_id==1 and g.touch_id==0
	var unchanged:bool=g.camera.global_basis.is_equal_approx(cam_basis)
	tap(0,l,false)
	var t:Vector3=g.player.position+Basis(Vector3.UP,g.yaw)*Vector3(0.43,0,-3.0)
	g.spawn_wave_actor("walker",t,0)
	var victim:Node3D=g.wave_actors.back()
	var hp:int=victim.get_meta("hp")
	steer(1,r+aim_direction.normalized()*74)
	step(1)
	var shot:bool=g.shots_in_flight.size()==1 and g.ammo==ammo-1
	var ray_projected:=false
	if shot:
		var vector:Vector3=g.shots_in_flight[-1].velocity
		var view:Vector2=g.camera.unproject_position(start+vector)-g.camera.unproject_position(start)
		ray_projected=view.normalized().dot(aim_direction.normalized())>0.998
	tap(1,r,false,true)
	var was_ammo:int=g.ammo
	g.advance_shots(0.17)
	var damage:=int(victim.get_meta("hp"))<hp
	step(3)
	var canceled:bool=g.look_id<0 and g.touch_id<0 and not g.top_controls.engaged and g.ammo==was_ammo
	g.set_camera_mode(false)
	var shoulder:bool=not g.top_down and g.camera.projection==Camera3D.PROJECTION_PERSPECTIVE and g.reticle.visible
	var results:=[toggles,fixed,hero_height>0.015 and hero_height<0.11,move_screen,aim_screen,unchanged,shot,ray_projected,damage,canceled,shoulder]
	print("NIGHT_CAMERA ",results," hero_height=",hero_height," view=",size)
	quit(0 if not results.has(false) else 1)
