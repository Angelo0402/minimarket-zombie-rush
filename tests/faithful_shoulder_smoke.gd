extends SceneTree
func _initialize()->void:
	call_deferred("run")

func run()->void:
	var g=(load("res://main.tscn") as PackedScene).instantiate()
	g.wave_mode=false
	root.add_child(g)
	g.set_process(false)
	await process_frame
	var rect:=root.get_visible_rect()
	g.set_camera_mode(false)
	g.player.position=Vector3(-1.2,0,5.25)
	g.yaw=0
	g.pitch=0
	g.move_camera()
	var center:Vector2=g.camera.unproject_position(g.player.position+Vector3.UP*0.9)/rect.size
	var shoes:Vector2=g.camera.unproject_position(g.player.position)/rect.size
	var crown:Vector2=g.camera.unproject_position(g.player.position+Vector3.UP*1.77)/rect.size
	var initial_direction:Vector3=-g.camera.basis.z
	var lower_left:bool=center.x>0.17 and center.x<0.27 and crown.y>0.39 and crown.y<0.57 and shoes.y>0.89 and shoes.y<0.99
	var baseline:bool=OS.get_cmdline_user_args().has("--baseline")
	var headless:=DisplayServer.get_name()=="headless"
	# Headless Godot exposes a square virtual surface, not either landscape profile.
	# Check viewport framing under the X11 real-render harness instead.
	g.enemy.position=g.camera.project_position(rect.size*0.5,7.4)-Vector3.UP
	g.enemy.rotation.y=0
	if not headless:
		await process_frame
		await RenderingServer.frame_post_draw
		var path:=OS.get_environment("SHOULDER_CAPTURE")
		if not path.is_empty():
			root.get_texture().get_image().save_png(path)
	g.fire()
	g.advance_shots(0.40)
	var live_aim:bool=g.hits==1 and g.enemy_recoil>0.0
	g.player.position=Vector3(3,0,10.2)
	g.yaw=PI
	g.move_camera()
	var short_boom:float=g.camera_extension
	var wall:bool=g.camera.position.z>9.45 and g.camera.position.z<10.2 and short_boom<1.1
	var consistent_axis:bool=(-g.camera.basis.z).is_equal_approx(Basis(Vector3.UP,PI)*initial_direction)
	var hero_hidden:bool=not g.player.visible
	g.player.position=Vector3(0,0,17)
	g.yaw=0
	g.move_camera(1.0/60.0)
	var restored:bool=g.camera_extension>short_boom and g.camera_extension<2.9
	for i in range(120):
		g.move_camera(1.0/60.0)
	restored=restored and g.player.visible and g.camera_extension>2.8
	g.set_camera_mode(true)
	var top_down:bool=g.camera.projection==Camera3D.PROJECTION_ORTHOGONAL and g.player.visible and not g.overhead_panels[0].visible
	print("SHOULDER aspect/center/crown/feet ", [rect.size,center,crown,shoes], " lower-left/reticle-hit/wall/axis/hero-hidden/restore/top-down ",[lower_left,live_aim,wall,consistent_axis,hero_hidden,restored,top_down])
	quit(0 if baseline or ((lower_left or headless) and live_aim and wall and consistent_axis and hero_hidden and restored and top_down) else 1)
