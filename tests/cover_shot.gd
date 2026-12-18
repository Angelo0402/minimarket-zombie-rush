extends SceneTree

func _initialize()->void:
	call_deferred("run")

func run()->void:
	var g:Node3D=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	current_scene=g
	g.set_process(false)
	g.ui.hide()
	g.pause_panel.hide()
	g.upgrade_kiosk.hide()
	for enemy in g.wave_actors:
		enemy.hide()
	g.player.position=Vector3(0.8,0,15.8)
	g.player.rotation.y=0.0
	var j:=0
	for loc in [Vector3(-1.65,0,14.8),Vector3(2.45,0,15.4),Vector3(2.7,0,17.2),Vector3(-1.05,0,17.1),Vector3(-2.85,0,16.15),Vector3(3.95,0,15.2)]:
		var z:=Node3D.new()
		g.add_child(z)
		z.position=loc
		g.character(z,true,"brute" if j==2 else "runner" if j%2==0 else "walker")
		z.scale=Vector3.ONE*(1.36 if j==2 else 1.0)
		var toward:Vector3=g.player.position-z.position
		z.rotation.y=atan2(toward.x,toward.z)
		g.ZombieMotion.animate(z,"brute" if j==2 else "walker",0.55,0.28,0.0,0.085)
		j+=1
	g.camera.position=Vector3(0.8,1.88,11.65)
	g.camera.look_at(Vector3(2.13,1.06,16.0))
	g.light_flash.global_position=g.player.position+Vector3(0.43,1.04,-0.80)
	g.light_flash.light_energy=4.2
	var burst:Node3D=Node3D.new()
	g.add_child(burst)
	burst.position=g.light_flash.position
	for axis in [Vector3(0.08,0.36,0.09),Vector3(0.32,0.08,0.09),Vector3(0.13,0.13,0.45)]:
		g.box(burst,Vector3.ZERO,axis,g.pistol_glow)
	for i in range(5):
		await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	var path:=ProjectSettings.globalize_path("res://menu/cover.png")
	var result:=image.save_png(path)
	print("COVER ",result)
	quit(result)
