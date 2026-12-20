extends "res://tests/day_chapter_smoke.gd"
func run()->void:
	root.size=Vector2i(1170,540)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	g=current_scene
	g.set_process(false)
	g.intro_playing=false
	g.player.position=Vector3(0,0,60.8)
	var profile:Environment=g.get_world_3d().environment
	var sky:=profile.background_color
	var energy:=profile.ambient_light_energy
	key(KEY_E)
	assert(await wait_side(true))
	assert(g.get_world_3d().environment==profile)
	for z in [80.0, 120.0, 170.0, 204.0]:
		g.player.position.z=z
		g.day_exteriors.refresh_zone(z)
		assert(g.get_world_3d().environment==profile)
		assert(profile.background_color==sky and profile.ambient_light_energy==energy)
	g.player.position=Vector3(0,0,66)
	key(KEY_E)
	assert(await wait_side(false))
	assert(g.get_world_3d().environment==profile)
	assert(g.get_node_or_null("DayExteriorLight")==null)
	print("PASS same WorldEnvironment on departure, Sunline exterior zones, and return")
	quit()
