extends "res://tests/market_block_smoke.gd"
## True title/play and touch input. Sample renderer-facing visibility of actual meshes,
## not pixels. Run --headless --fixed-fps 60 with an isolated user://.
func run() -> void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g = current_scene
	for frame in 1000:
		if not g.intro_playing: break
		await process_frame
	var district: Node3D = g.get_node("DistritoV3PRUEBA")
	var models := district.find_children("int__*", "MeshInstance3D", true, false)
	if models.is_empty(): quit(1); return
	var sample: MeshInstance3D = models[0]
	var edge := district.global_position.z + 30.0
	g.player.position = Vector3(0,0,edge-1.5)
	g.yaw = 0.0
	var anchor := root.get_visible_rect().size*Vector2(0.23,0.56)
	var look := root.get_visible_rect().size*Vector2(0.78,0.30)
	var toggles := 0
	var reached := 0
	var previous := sample.is_visible_in_tree()
	var yaw_start: float = g.yaw
	for stage in 6:
		var goal := edge + (-0.70 if stage%2 == 0 else 0.70)
		tap(8,anchor,true)
		for frame in 160:
			var distance: float = goal-g.player.position.z
			if absf(distance)<0.13: reached += 1; break
			var drag := InputEventScreenDrag.new()
			drag.index=8; drag.position=anchor+Vector2(0,signf(distance)*74.0)
			root.push_input(drag,true)
			await process_frame
			if sample.is_visible_in_tree()!=previous:
				toggles+=1; previous=sample.is_visible_in_tree()
		tap(8,anchor,false)
		tap(9,look,true)
		var spin := InputEventScreenDrag.new()
		spin.index=9; spin.position=look+Vector2(2,0); spin.relative=Vector2(2,0)
		root.push_input(spin,true); tap(9,look,false)
		for hold in 45:
			await process_frame
			if sample.is_visible_in_tree()!=previous:
				toggles+=1; previous=sample.is_visible_in_tree()
	var ok := reached==6 and toggles<=1 and absf(g.yaw-yaw_start)>0.01 and g==current_scene
	print("DISTRICT_TEMPORAL_VISIBLE ", "PASS" if ok else "FAIL"," targets=",reached,"/6 sampled_switches=",toggles," yaw_delta=",g.yaw-yaw_start," pos=",g.player.position)
	quit(0 if ok else 1)
