extends SceneTree
## PRUEBA skills: endcard records, new-best once, worse run keeps best, flag off.
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var Card = load("res://run_end_card.gd")
	var f := ConfigFile.new()
	f.set_value("records", "best_wave", 0)
	f.set_value("records", "best_kills", 0)
	f.save("user://records.cfg")
	var a: Dictionary = Card.record_run(3, 12)
	var b: Dictionary = Card.record_run(2, 20)
	var c: Dictionary = Card.record_run(3, 5)
	var ok: bool = a.new_best and a.best_wave == 3 and not b.new_best and b.best_wave == 3 and b.best_kills == 20 and not c.new_best and Card.enabled()
	f.load("user://records.cfg")
	f.set_value("endcard", "enabled", false)
	f.save("user://records.cfg")
	ok = ok and not Card.enabled()
	# restore defaults for player
	f.set_value("endcard", "enabled", true)
	f.set_value("records", "best_wave", 0)
	f.set_value("records", "best_kills", 0)
	f.save("user://records.cfg")
	print("RUN_END_CARD_SMOKE ", "PASS" if ok else "FAIL", " ", a, " ", b)
	quit(0 if ok else 1)
