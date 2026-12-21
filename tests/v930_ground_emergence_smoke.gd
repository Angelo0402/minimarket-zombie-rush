extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g = current_scene
	var frames := 0
	while g.intro_playing and frames < 1000:
		await process_frame
		frames += 1
	var enemy: Node3D
	frames = 0
	while not is_instance_valid(enemy) and frames < 320:
		for unit in g.wave_actors:
			if unit.has_meta(&"d1_ground_elapsed"):
				enemy = unit
				break
		if not is_instance_valid(enemy):
			await process_frame
		frames += 1
	if not is_instance_valid(enemy):
		print("GROUND FAIL no natural emergence; live=",g.wave_actors.size()," pending=",g.wave_queue.size())
		quit(1)
		return
	var origin := enemy.position
	var body := enemy.get_node("Body") as Node3D
	var left := body.get_node("ArmL") as Node3D
	var low := body.position.y
	var hp: int = enemy.get_meta("hp")
	var count_before: int = g.enemies_downed
	var from := origin + Vector3(0,1,0.75)
	var to := origin + Vector3(0,1,-0.15)
	var untargetable: bool = g.nearest_contact(from,to).get("actor") != enemy
	g.hit_wave_enemy(enemy,origin,1)
	var undamaged: bool = int(enemy.get_meta("hp")) == hp
	var moved := false
	var gestured := false
	var attacked := false
	var middle_y := low
	frames = 0
	while enemy.has_meta(&"d1_ground_elapsed") and frames < 95:
		await process_frame
		frames += 1
		moved = moved or enemy.position != origin
		gestured = gestured or absf(left.rotation.x) > 0.6
		middle_y = maxf(middle_y,body.position.y)
		attacked = attacked or float(enemy.get_meta("attack")) >= 0.0
	var same_once: bool = g.wave_actors.count(enemy) == 1
	var clear: bool = not enemy.has_meta(&"d1_ground_elapsed") and absf(body.position.y)<0.04 and g.nearest_contact(from,to).get("actor") == enemy
	g.hit_wave_enemy(enemy,origin,1)
	var resumed: bool = int(enemy.get_meta("hp")) == hp-1 and g.enemies_downed == count_before
	var passed: bool = low < -1.25 and middle_y > low+1.15 and not moved and gestured and not attacked and untargetable and undamaged and resumed and clear and same_once and g.wave == 1
	print("GROUND source=actual_wave open_y=",low," last_y=",body.position.y," frames=",frames," protected=",untargetable and undamaged," restored=",clear," resumed=",resumed," gestured=",gestured," moved=",moved," same_actor=",same_once," pass=",passed)
	quit(0 if passed else 1)
