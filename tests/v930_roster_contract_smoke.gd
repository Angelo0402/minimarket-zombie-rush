extends SceneTree
const Session=preload("res://coop/coop_session.gd")

func _initialize()->void:
	run.call_deferred()

func run()->void:
	create_timer(25).timeout.connect(func():quit(2))
	var ok:=Session.CHARACTERS==["hero_a","hero_b","hero_c","hero_d"]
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
	ok=ok and accepted==20 and not Session.valid_preset(5) and not Session.valid_character("hero_e")
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.multiplayer_button.pressed.emit()
	await scene_changed
	var lobby=current_scene
	ok=ok and lobby.from_menu and lobby.session.seat_of(1).get("character")=="hero_a"
	# This checks the host's local seat, not successful network connectivity.
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	while g.intro_playing or not is_instance_valid(g.player):await physics_frame
	var shell=g.player.get_node_or_null("CharacterSkeleton/OrganicSurvivorSkin")
	ok=ok and g.district==1 and is_instance_valid(shell) and shell.is_visible_in_tree()
	print("ROSTER_CONTRACT accepted=",accepted," solo_default=",is_instance_valid(shell)," pass=",ok)
	quit(0 if ok else 1)
