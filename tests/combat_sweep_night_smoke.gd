extends SceneTree

var g
var checks := {}
func _initialize() -> void:
	call_deferred("run")

func tap_fire() -> void:
	g.fire_cd = 0.0
	for pressed: bool in [true,false]:
		var e := InputEventScreenTouch.new()
		e.index = 7
		e.position = g.fire_button_center()
		e.pressed = pressed
		root.push_input(e,true)

func tap_arc() -> void:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_E
	e.pressed = true
	root.push_input(e,true)

func run() -> void:
	root.size = Vector2i(1560,720)
	g = load("res://levels/night_district.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.top_down = true
	g.yaw = 0.0
	g.player.position = Vector3(0,0,15)
	g.equip(false)
	g.move_camera()
	var near: Node3D = g.wave_actors[0]
	var far: Node3D = g.wave_actors[1]
	for actor: Node3D in g.wave_actors:
		actor.position = Vector3(7,0,-6)
	near.position = Vector3(.43,0,13)
	far.position = Vector3(.43,0,10)
	near.set_meta("kind","walker")
	far.set_meta("kind","walker")
	near.set_meta("hp",2)
	far.set_meta("hp",3)
	var n = g.night_combat
	var old_boxes: Array = g.map_boxes.duplicate()
	g.map_boxes.clear()
	g.cars.clear()
	var muzzle_wall := AABB(Vector3(-.85,0,14.62),Vector3(1.7,2,.10))
	g.map_boxes.append(muzzle_wall)
	var ammo: int = g.pistol_ammo
	tap_fire()
	checks.real_touch_round = g.shots_in_flight.size() == 1 and g.pistol_ammo == ammo-1
	if g.shots_in_flight.size()==1:
		checks.same_visible_muzzle = g.shots_in_flight[0].node.global_position.is_equal_approx(g.light_flash.global_position)
	g.advance_shots(.6)
	checks.no_muzzle_through_cover = near.get_meta("hp")==2 and far.get_meta("hp")==3 and g.shots_in_flight.is_empty()
	var embedded: Dictionary = g.nearest_contact(Vector3(0,1,14.68),Vector3(0,1,10))
	checks.embedded_solid = embedded.kind==1 and embedded.t==0.0
	g.map_boxes.clear()
	tap_fire()
	g.advance_shots(.6)
	checks.nearest_only_nonfatal_no_combo = near.get_meta("hp")==1 and far.get_meta("hp")==3 and n.combo==0 and n.kills==0
	tap_fire()
	tap_fire()
	g.advance_shots(.6)
	checks.two_rounds_first_confirmed_kill = not g.wave_actors.has(near) and far.get_meta("hp")==2 and n.kills==1 and n.combo==1 and n.score==100
	await create_timer(.53).timeout
	checks.one_coin_for_first_kill = g.drops.size()==1
	tap_arc()
	checks.arc_one_new_kill = n.last_arc_hits==1 and not g.wave_actors.has(far) and n.kills==2 and n.combo==2 and n.score==300
	tap_arc()
	checks.no_reaward = n.kills==2 and n.combo==2
	await create_timer(.53).timeout
	checks.coin_per_kill = g.drops.size()==2
	g.map_boxes.assign(old_boxes)
	g.set_process(true)
	paused = true
	var time_before: float = n.combo_left
	await create_timer(.8).timeout
	checks.paused_combo_clock = is_equal_approx(n.combo_left,time_before) and n.combo==2
	paused = false
	# Enemies and other gameplay remain in the actual scene. Feed a bounded gameplay
	# clock delta directly so expiration is testable without relying on render speed.
	g._process(time_before+.02)
	checks.game_time_expires_combo = n.combo==0 and n.peak_combo==2
	print("COMBAT SWEEP NIGHT ",checks)
	quit(1 if checks.values().has(false) else 0)
