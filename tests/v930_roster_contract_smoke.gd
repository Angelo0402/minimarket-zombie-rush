extends SceneTree
const Session=preload("res://coop/coop_session.gd")

func _initialize()->void:
	run.call_deferred()

func run()->void:
	create_timer(25).timeout.connect(func():quit(2))
	var ok:=Session.CHARACTERS==["tactical","rescue","police","medic","military","operator_sand","operator_black","operator_gray","operator_olive","operator_street"]
	var accepted:=0
	for preset in 5:
		var s=Session.new()
		for i in 4:
			var id:String=Session.CHARACTERS[i]
			ok=ok and s.join(i+1,id,preset)==""
			var seat:Dictionary=s.seat_of(i+1)
			ok=ok and seat.get("character")==id and seat.get("preset")==preset
			if i==0:ok=ok and s.join(99,id,preset)!=""
			accepted+=int(seat.get("character")==id)
		var mirror=Session.new()
		mirror.apply_snapshot(s.snapshot())
		ok=ok and mirror.seats==s.seats
	ok=ok and accepted==20 and not Session.valid_preset(5) and not Session.valid_character("hero_x")
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.multiplayer_button.pressed.emit()
	await scene_changed
	var lobby=current_scene
	# Menu lobby seats nobody until the player picks HOST (LAN flow).
	ok=ok and lobby.from_menu and lobby.session.seat_of(1).is_empty()
	lobby.host_button.pressed.emit()
	await process_frame
	ok=ok and lobby.role=="host" and Session.CHARACTERS.has(String(lobby.session.seat_of(1).get("character","")))
	# This checks the host's local seat, not successful network connectivity.
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	while g.intro_playing or not is_instance_valid(g.player):await physics_frame
	var angelo_root=g.player.get_meta("angelo_character") if g.player.has_meta("angelo_character") else null
	var stray:=0
	var stack:Array=[g.player]
	while not stack.is_empty():
		var n:Node=stack.pop_back()
		for c in n.get_children(): stack.append(c)
		if n is GeometryInstance3D and n.is_visible_in_tree():
			var under_angelo:=false
			var held:=false
			var a:Node=n
			while a!=null:
				if a==angelo_root: under_angelo=true
				if a.has_meta("held_item"): held=true
				a=a.get_parent()
			if not under_angelo and not held: stray+=1
	ok=ok and g.district==1 and is_instance_valid(angelo_root) and stray==0
	print("ROSTER_CONTRACT accepted=",accepted," angelo=",is_instance_valid(angelo_root)," stray_visible=",stray," pass=",ok)
	quit(0 if ok else 1)
