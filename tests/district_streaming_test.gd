extends SceneTree
## Unit test: district streaming distance decisions (hysteresis, LOD tiers,
## culling band, node budget, eviction, threaded load/unload).
## Run: godot --headless --path . --script tests/district_streaming_test.gd

const Streaming := preload("res://levels/district_streaming.gd")
const FIXTURE := "user://district_streaming_fixture.tscn"

var failures: int = 0


func check(name: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + name)
	if not ok:
		failures += 1


func _initialize() -> void:
	call_deferred("run")


func make_district_node() -> Node3D:
	var district := Node3D.new()
	district.name = "FakeDistrict"
	var mesh := MeshInstance3D.new()
	mesh.name = "Block"
	mesh.mesh = BoxMesh.new()
	district.add_child(mesh)
	var detail := Node3D.new()
	detail.name = "Detail"
	detail.add_to_group("lod_detail")
	district.add_child(detail)
	return district


func save_fixture() -> bool:
	var district := make_district_node()
	for child in district.get_children():
		child.owner = district
	var packed := PackedScene.new()
	var ok: bool = packed.pack(district) == OK and ResourceSaver.save(packed, FIXTURE) == OK
	district.free()
	return ok


func run() -> void:
	# --- Pure distance decisions -------------------------------------------
	check("no load outside load_radius", not Streaming.wants_resident(95.0, false, 90.0, 120.0))
	check("load at load_radius", Streaming.wants_resident(90.0, false, 90.0, 120.0))
	check("hysteresis band keeps resident", Streaming.wants_resident(110.0, true, 90.0, 120.0))
	check("unload past unload_radius", not Streaming.wants_resident(121.0, true, 90.0, 120.0))
	check("edge distance subtracts radius", Streaming.edge_distance(Vector3(100, 0, 0), Vector3.ZERO, 30.0) == 70.0)
	check("edge distance clamps at zero", Streaming.edge_distance(Vector3(10, 0, 0), Vector3.ZERO, 30.0) == 0.0)
	check("budget exact fit", Streaming.fits_budget(50, 50, 100))
	check("budget over by one", not Streaming.fits_budget(50, 51, 100))

	var lod := Streaming.Lod
	check("lod near", Streaming.lod_for_distance(10.0, 35.0, 65.0, 90.0, lod.HIDDEN, 6.0) == lod.NEAR)
	check("lod mid", Streaming.lod_for_distance(50.0, 35.0, 65.0, 90.0, lod.HIDDEN, 6.0) == lod.MID)
	check("lod far", Streaming.lod_for_distance(80.0, 35.0, 65.0, 90.0, lod.HIDDEN, 6.0) == lod.FAR)
	check("lod hidden past load", Streaming.lod_for_distance(100.0, 35.0, 65.0, 90.0, lod.HIDDEN, 6.0) == lod.HIDDEN)
	check("lod hysteresis holds near", Streaming.lod_for_distance(38.0, 35.0, 65.0, 90.0, lod.NEAR, 6.0) == lod.NEAR)
	check("lod drops past dead band", Streaming.lod_for_distance(42.0, 35.0, 65.0, 90.0, lod.NEAR, 6.0) == lod.MID)
	check("lod hysteresis holds mid inward", Streaming.lod_for_distance(33.0, 35.0, 65.0, 90.0, lod.MID, 6.0) == lod.MID)
	check("lod rises past dead band", Streaming.lod_for_distance(28.0, 35.0, 65.0, 90.0, lod.MID, 6.0) == lod.NEAR)
	check("lod hysteresis holds far in band", Streaming.lod_for_distance(95.0, 35.0, 65.0, 90.0, lod.FAR, 6.0) == lod.FAR)
	check("lod hidden past band", Streaming.lod_for_distance(97.0, 35.0, 65.0, 90.0, lod.FAR, 6.0) == lod.HIDDEN)

	# --- Integration: LOD, culling band, unload -----------------------------
	var streaming: Node3D = Streaming.new()
	root.add_child(streaming)
	await process_frame
	var district := make_district_node()
	check("register node district", streaming.register_district_node(&"a", Vector3.ZERO, district, 80))
	var dup := make_district_node()
	check("duplicate id rejected", not streaming.register_district_node(&"a", Vector3.ZERO, dup, 1))
	dup.free()
	check("negative cost rejected", not streaming.register_district(&"bad", Vector3.ZERO, FIXTURE, -1))
	var mesh := district.get_node("Block") as MeshInstance3D
	var detail := district.get_node("Detail") as Node3D

	streaming.update_streaming(Vector3(10, 0, 0))
	check("near: lod NEAR", streaming.lod_of(&"a") == lod.NEAR)
	check("near: visible + detail on", district.visible and detail.visible)
	check("near: visibility range open", mesh.visibility_range_end == 0.0)

	streaming.update_streaming(Vector3(50, 0, 0))
	check("mid: lod MID, detail culled", streaming.lod_of(&"a") == lod.MID and not detail.visible)
	check("mid: visibility_range_end capped", mesh.visibility_range_end == streaming.unload_radius)
	check("mid: fade margin set", mesh.visibility_range_end_margin == streaming.lod_hysteresis)

	streaming.update_streaming(Vector3(80, 0, 0))
	check("far: lod FAR, shadow off", streaming.lod_of(&"a") == lod.FAR and mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	streaming.update_streaming(Vector3(105, 0, 0))
	check("band: still resident", streaming.state_of(&"a") == Streaming.State.LOADED)
	check("band: culled hidden", streaming.lod_of(&"a") == lod.HIDDEN and not district.visible)
	check("band: budget still held", streaming.nodes_used() == 80 and streaming.resident_count() == 1)

	streaming.update_streaming(Vector3(130, 0, 0))
	check("past unload: freed", streaming.state_of(&"a") == Streaming.State.UNLOADED)
	check("past unload: budget released", streaming.nodes_used() == 0 and streaming.resident_count() == 0)
	streaming.queue_free()
	await process_frame

	# --- Integration: budget eviction + threaded load -----------------------
	check("fixture scene saved", save_fixture())
	var budgeted: Node3D = Streaming.new()
	budgeted.max_nodes_budget = 100
	root.add_child(budgeted)
	await process_frame
	check("register far resident", budgeted.register_district_node(&"far", Vector3(60, 0, 0), make_district_node(), 80))
	check("register near scene", budgeted.register_district(&"near", Vector3(10, 0, 0), FIXTURE, 50))
	budgeted.update_streaming(Vector3.ZERO)
	check("nearer district evicts farther to fit budget", budgeted.state_of(&"far") == Streaming.State.UNLOADED)
	for i in 240:
		if budgeted.state_of(&"near") == Streaming.State.LOADED:
			break
		budgeted.update_streaming(Vector3.ZERO)
		await process_frame
	check("threaded load completes", budgeted.state_of(&"near") == Streaming.State.LOADED)
	check("budget respected after eviction", budgeted.nodes_used() == 50 and budgeted.resident_count() == 1)

	check("register over-budget candidate", budgeted.register_district(&"extra", Vector3(20, 0, 0), FIXTURE, 60))
	budgeted.update_streaming(Vector3.ZERO)
	check("candidate blocked when only nearer resident could evict", budgeted.state_of(&"extra") == Streaming.State.UNLOADED)
	check("budget never exceeded", budgeted.nodes_used() <= 100)

	print("district_streaming_test: %s (%d failures)" % ["PASS" if failures == 0 else "FAIL", failures])
	quit(1 if failures > 0 else 0)
