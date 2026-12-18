extends SceneTree
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var g=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	g.set_process(false)
	await process_frame
	var kit=g.get_node("WestFirstAid")
	g.player.position=kit.position
	g.health=100
	kit._process(0.1)
	var full:bool=not kit.used and kit.visible
	g.health=70
	paused=true
	await process_frame
	var paused_safe:bool=g.health==70 and not kit.used
	paused=false
	kit._process(0.1)
	var heals:bool=g.health==90 and kit.used and not kit.visible
	g.health=40
	kit._process(0.1)
	var once:bool=g.health==40
	var fresh=(load("res://levels/west_first_aid.gd") as GDScript).new()
	fresh.game=g
	g.add_child(fresh)
	g.health=90
	fresh._process(0.1)
	var clamped:bool=g.health==100
	var d2=(load("res://levels/service_lot.tscn") as PackedScene).instantiate()
	root.add_child(d2)
	var other:bool=not d2.has_node("WestFirstAid")
	print("FIRST AID ",[full,paused_safe,heals,once,clamped,other])
	quit(0 if full and paused_safe and heals and once and clamped and other else 1)
