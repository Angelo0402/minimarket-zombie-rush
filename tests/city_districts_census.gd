extends SceneTree
## Census + budget guard for the giant city ring (PRUEBA, asiento DISTRITOS).
## Asserts: 8 districts + skyline, 2 MultiMesh batches each, instance/tri
## budgets for Galaxy 60fps, zero lights/labels, no district rect touching
## the playable core, avenues continuing the plaza axes, deterministic
## rebuild, streaming toggle, and the real district-1 scene mounting it.
## Run: godot --headless --path . --fixed-fps 60 --script res://tests/city_districts_census.gd
const City := preload("res://levels/city_districts.gd")
const BUDGET := {"nodes": 30, "batches": 18, "instances": 3500, "tris": 42000}
var fails: Array[String] = []

func check(name: String, ok: bool) -> void:
	print("CITY ", name, "=", ok)
	if not ok:
		fails.append(name)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	create_timer(120.0).timeout.connect(func() -> void: quit(2)) # watchdog
	# Layout data: ring tiles around the core, never over it.
	var rects_clear := true
	for district in City.DISTRICTS:
		if (district["rect"] as Rect2).intersects(City.CORE):
			rects_clear = false
	check("district_rects_clear_of_core", rects_clear)
	check("eight_districts", City.DISTRICTS.size() == 8)
	check("avenue_x0_continues_plaza", City.AVENUES["vertical_x"].has(0.0))
	check("avenue_z55_continues_plaza", City.AVENUES["horizontal_z"].has(55.0))

	var host := Node3D.new()
	root.add_child(host)
	var city: Node3D = City.build(host)
	var census: Dictionary = City.census(city)
	print("CITY_DISTRICTS census=", census)
	check("districts_9_with_skyline", census["districts"] == 9)
	check("nodes_budget", census["nodes"] <= BUDGET["nodes"])
	check("batches_budget", census["batches"] <= BUDGET["batches"])
	check("instances_budget", census["instances"] <= BUDGET["instances"])
	check("tris_budget", census["tris"] <= BUDGET["tris"])
	check("zero_lights", census["lights"] == 0)
	check("zero_labels", census["labels"] == 0)
	check("city_is_big", census["instances"] > 800)

	# Deterministic: a second build produces the identical census.
	var host2 := Node3D.new()
	root.add_child(host2)
	var census2: Dictionary = City.census(City.build(host2))
	check("deterministic_rebuild", census2["instances"] == census["instances"]
		and census2["tris"] == census["tris"])
	host2.queue_free()

	# Streaming toggle: far away hides districts, skyline always stays;
	# back at the minimarket everything is visible again.
	var far_visible: int = City.update_streaming(city, Vector3(900, 0, 900), 120.0)
	check("streaming_hides_far", far_visible == 1)
	var near_visible: int = City.update_streaming(city, Vector3(0, 0, 27), 400.0)
	check("streaming_shows_near", near_visible == 9)
	host.queue_free()
	await process_frame

	# Integration: the real district-1 scene mounts the ring exactly once.
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	for i in range(4):
		await process_frame
	var mounted: Node = scene.get_node_or_null("CityDistricts")
	check("mounted_in_district1", mounted != null)
	if mounted != null:
		var live: Dictionary = City.census(mounted)
		print("CITY_DISTRICTS live_census=", live)
		check("live_census_matches", live["instances"] == census["instances"])
		check("player_still_spawns", is_instance_valid(scene.get("player")))
	print("CITY_DISTRICTS fails=", fails)
	quit(0 if fails.is_empty() else 1)
