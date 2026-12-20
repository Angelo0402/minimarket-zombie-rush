extends SceneTree
## Bloque7 smoke: endless director llama specials, revive/down crawl.
const D := preload("res://coop/round_director.gd")
const R := preload("res://coop/revive.gd")
var fails: Array[String] = []
func check(n: String, c: bool) -> void:
	print("B7 ", n, "=", c)
	if not c: fails.append(n)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	# Director endless specials: dogs 5/10/15, boss 11/22, mixed 20/25.
	check("director_specials", D.phase_for(5) == "dogs" and D.phase_for(10) == "dogs" and D.phase_for(15) == "dogs" and D.phase_for(11) == "boss" and D.phase_for(22) == "boss" and D.phase_for(20) == "mixed" and D.phase_for(25) == "mixed" and D.phase_for(16) == "active" and D.phase_for(4) == "active")
	var d = D.new(1)
	d.round_num = 19
	var r20: Dictionary = d.begin_round()
	var dogs := 0
	for k in d.queue: if k == "dog": dogs += 1
	check("mixed20_dogs_in_zombies", r20.phase == "mixed" and dogs >= 4 and dogs < d.queue.size() and d.cap() == 10)
	check("hp_scales_round", D.hp_bonus_for(1, "walker") == 0 and D.hp_bonus_for(9, "walker") == 2 and D.hp_bonus_for(22, "boss") == 4 and D.hp_bonus_for(15, "dog") == 2)
	# Revive pure: down 60s, no auto, hold 5s range, half hp, decay, wipe, respawn.
	var r = R.new()
	r.add_player(1, 100); r.add_player(2, 100)
	check("down_ok", r.down(1).ok and r.is_downed(1) and not r.team_wipe())
	r.tick(10.0)
	check("no_auto_revive_bleed", r.is_downed(1))
	check("revive_range_block", not r.hold(2, 1, 1.0, 3.0).ok and r.progress(1) == 0.0)
	check("revive_hold_partial", r.hold(2, 1, 2.5, 1.0).ok and absf(r.progress(1) - 0.5) < 0.01)
	r.tick(0.1); r.tick(1.0) # holder stopped: decay after re-assert lapses
	check("revive_decay", r.progress(1) < 0.5)
	var done: Dictionary = r.hold(2, 1, 5.0, 1.0)
	check("revived_half_hp", done.get("revived", false) and int(done.hp) == 50 and not r.is_downed(1))
	r.down(1); r.down(2)
	check("team_wipe_all_down", r.team_wipe())
	r.tick(61.0)
	check("bled_out_dead", r.is_dead(1) and r.is_dead(2))
	var resp: Dictionary = r.respawn_next_round(1)
	check("respawn_next_round_rules", resp.ok and resp.keep_money and resp.lose_other_guns and int(resp.hp) == 100)
	# Main endless loop: round4 clear -> break -> director calls ROUND 5 dogs.
	var g = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	g.set_process(false)
	await process_frame
	g.player.position = Vector3(0, 0, 10.8)
	g.yaw = PI; g.pitch = -0.08; g.move_camera()
	var info: Dictionary = g.start_endless(4)
	check("endless_r4_normal", g.endless_mode and info.phase == "active" and g.endless_round == 4 and g.wave_actors.size() == 4 and is_instance_valid(g.companion))
	g.wave_queue.clear()
	var actors: Array = g.wave_actors.duplicate()
	for a in actors:
		g.hit_wave_enemy(a, a.position + Vector3.UP * 0.5, 99, Vector3(0, 0, 1))
	check("endless_clear_break_no_district", g.wave_delay > 0.0 and not g.wave_cleared and g.banner.text == "ROUND 4 CLEARED")
	g.wave_delay = 0.01
	g.process_wave(0.02)
	check("director_calls_dogs5", g.endless_round == 5 and g.special_round == 5 and g.special_phase == "dogs" and g.wave_actors.size() >= 3 and g.alarm_car >= 0)
	var dog_kind := true
	for a in g.wave_actors: dog_kind = dog_kind and a.get_meta("kind") == "dog"
	check("dogs5_actors", dog_kind)
	# Down crawl + companion revive in real scene.
	g.health = 30
	g.hurt_player(99, g.player.position + Vector3(0, 0, 2))
	check("player_down_not_restart", g.player_downed and g.health == 0 and not g.resetting_run)
	check("crawl_speed", absf(g.movement_speed(Vector2(0, -1)) - R.CRAWL_SPEED) < 0.001)
	var ammo_before: int = g.ammo
	g.fire_cd = 0.0; g.fire()
	check("downed_cannot_fire", g.ammo == ammo_before)
	g.companion.position = g.player.position + Vector3(1.05, 0, 0.35)
	for i in range(60):
		g.update_endless(0.1)
		if not g.player_downed: break
	check("companion_revives_half", not g.player_downed and g.health == g.max_health() / 2 and g.banner.text == "REVIVED")
	# Endless continues past special: clear dogs -> break -> round 6 normal.
	g.wave_queue.clear()
	actors = g.wave_actors.duplicate()
	for a in actors:
		g.hit_wave_enemy(a, a.position + Vector3.UP * 0.5, 99, Vector3(0, 0, 1))
	check("dogs_clear_endless_break", g.wave_delay > 0.0 and g.special_round == 0 and g.banner.text == "HOUNDS CLEARED")
	g.wave_delay = 0.01
	g.process_wave(0.02)
	check("endless_round6_normal", g.endless_round == 6 and g.special_round == 0 and g.wave_actors.size() >= 3)
	print("BLOQUE7 ENDLESS REVIVE RESULT ", "PASS" if fails.is_empty() else "FAIL " + str(fails))
	quit(0 if fails.is_empty() else 1)
