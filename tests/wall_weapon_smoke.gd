extends SceneTree
func _initialize()->void:
	call_deferred("run")
func labels_empty(n:Node)->bool:
	for c in n.find_children("*","Label3D",true,false):
		if (c as Label3D).text.strip_edges()!="":
			return false
	return true
func run()->void:
	var g:Node=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	current_scene=g
	for i in range(120):
		await process_frame
		if is_instance_valid(g.get("wall_weapon")):
			break
	var w:Node=g.wall_weapon
	var checks:={}
	checks["wall_exists"]=is_instance_valid(w)
	if not checks["wall_exists"]:
		print("WALL_WEAPON ",checks); quit(1); return
	g.intro_playing=false
	g.player.position=w.position+Vector3(0,0,1.4)
	g.money=10
	w.interact()
	checks["no_money_no_buy"]=g.money==10 and not g.upgrades.has("smg")
	g.money=30
	w.interact()
	checks["buy_once"]=g.money==0 and g.upgrades.has("smg") and g.special_weapon=="smg" and int(g.special_ammo.get("smg",0))==20
	w.interact()
	checks["repeat_no_charge"]=g.money==0
	g.player.position=w.position+Vector3(0,0,6)
	checks["out_of_range"]=not w.in_range()
	# no letters: wall, chest open/claim states, ammo drop
	checks["wall_no_letters"]=labels_empty(w)
	g.setup_checkpoint()
	var chest:Node=g.chest
	g.player.position=chest.position+Vector3(0,0,1.2)
	chest.interact()
	checks["chest_open_no_letters"]=labels_empty(chest)
	chest.interact()
	checks["chest_claim_no_letters"]=labels_empty(chest)
	g.spawn_ammo_drop(g.player.position+Vector3(2,0,0))
	checks["ammo_no_letters"]=g.ammo_drops.is_empty() or labels_empty(g.ammo_drops.back())
	# flinch: zombie in front hits, body leans back, then recovers
	g.health=100
	var body:Node3D=g.player.get_node("Body")
	g.hurt_player(12,g.player.position+Vector3(0,0,-1.2))
	var peak:=0.0
	for i in range(20):
		await process_frame
		peak=maxf(peak,absf(body.rotation.x)+body.position.length())
	print("FLINCHDBG peak=",peak," rot=",body.rotation)
	checks["flinch_leans_back"]=peak>0.08
	checks["flinch_counted"]=g.flinch_count>=1 and g.health==88
	await create_timer(0.55).timeout
	checks["flinch_recovers"]=body.rotation.length()<0.05
	var ok:=true
	for k in checks:
		ok=ok and bool(checks[k])
	print("WALL_WEAPON ",checks," PASS" if ok else " FAIL")
	quit(0 if ok else 1)
