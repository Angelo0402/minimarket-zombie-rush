extends SceneTree
## Companion runtime test PRUEBA — godot --headless --script res://companion/test_runtime.gd
const Brain := preload("res://companion/companion_brain.gd")

func _init() -> void:
	var fails := 0
	var b = Brain.new()
	for i in 4:
		b.set_order(i)
		print("ORDER ", i, " = ", b.order_name())
	if b.order_name() != "ATTACK":
		fails += 1
	# Follow para a 2.2 m
	b.set_order(0)
	print("FOLLOW 5m=", b.should_follow(5.0), " 2.2m=", b.should_follow(2.2), " 1m=", b.should_follow(1.0))
	if not b.should_follow(5.0) or b.should_follow(2.2):
		fails += 1
	# Revive sostenido 4s: 3.9 no, +0.2 si; interrupcion resetea
	b.set_order(2)
	b.reset_revive()
	var done := false
	for i in 39:
		done = b.tick_revive(0.1, 1.0, true)
	print("REVIVE 3.9s done=", done, " frac=", b.revive_fraction())
	if done:
		fails += 1
	done = b.tick_revive(0.2, 1.0, true)
	print("REVIVE 4.1s done=", done)
	if not done:
		fails += 1
	b.reset_revive()
	b.tick_revive(2.0, 1.0, true)
	b.tick_revive(0.1, 1.0, true, true)
	print("REVIVE interrumpido frac=", b.revive_fraction())
	if b.revive_fraction() != 0.0:
		fails += 1
	# Attack: vivo mas cercano <=18, muerto y lejos fuera
	var cands := [
		{"position": Vector3(3, 0, 0), "alive": false},
		{"position": Vector3(25, 0, 0), "alive": true},
		{"position": Vector3(10, 0, 0), "alive": true},
		{"position": Vector3(6, 0, 0), "alive": true},
	]
	var t: Variant = b.pick_attack_target(Vector3.ZERO, cands)
	print("ATTACK target=", t)
	if t == null or (t as Dictionary)["position"] != Vector3(6, 0, 0):
		fails += 1
	print("RESULTADO: ", "PASS" if fails == 0 else "FAIL %d" % fails)
	quit(0 if fails == 0 else 1)
