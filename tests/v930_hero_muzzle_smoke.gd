extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	create_timer(25).timeout.connect(func(): quit(2))
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g = current_scene
	while g.intro_playing or not is_instance_valid(g.player):
		await physics_frame
	g.aim(Vector2(45,-30))
	await physics_frame
	var gun: Node3D = g.pistol_mesh
	var fx: Node3D = g.muzzle_sprite
	var pitch := gun.rotation.x
	var ammo: int = g.pistol_ammo
	g.fire()
	var burst: bool = fx.is_visible_in_tree() and g.light_flash.light_energy > 0 and g.pistol_ammo == ammo-1 and fx.mount == gun
	var kick := 0.0
	for i in 25:
		await physics_frame
		kick = maxf(kick, absf(gun.rotation.x-pitch))
	var reset: bool = not fx.is_visible_in_tree() and is_zero_approx(g.light_flash.light_energy) and absf(gun.rotation.x-pitch)<0.001
	var ok := burst and kick > 0.1 and reset and gun.is_visible_in_tree()
	print("HERO_MUZZLE burst=",burst," peak_recoil_rad=",kick," reset=",reset," pass=",ok)
	quit(0 if ok else 1)
