extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	game.set_process(false)
	await process_frame
	var left:Node3D=game.wave_actors[0]
	var right:Node3D=game.wave_actors[1]
	left.rotation=Vector3.ZERO
	right.rotation=Vector3.ZERO
	left.set_meta("attack",0.2)
	game.hit_wave_enemy(left,left.position+Vector3.UP,1,Vector3.RIGHT)
	game.hit_wave_enemy(right,right.position+Vector3.UP,1,Vector3.LEFT)
	var signs:bool=left.get_node("Body").rotation.z < -0.38 and right.get_node("Body").rotation.z > 0.38
	var interrupted:bool=left.get_meta("attack")==-1.0 and left.get_meta("hp")==2 and left.rotation==Vector3.ZERO
	game.hit_wave_enemy(left,left.position+Vector3.UP,2,Vector3.BACK)
	await create_timer(0.6).timeout
	var fallen:bool=left.rotation.x < -1.4 and game.drops.size()==1 and not game.wave_actors.has(left)
	game.wave=3
	game.start_wave()
	var brute:Node3D=game.wave_actors.back()
	brute.rotation=Vector3.ZERO
	brute.set_meta("attack",0.22)
	game.hit_wave_enemy(brute,brute.position+Vector3.UP,1,Vector3.RIGHT)
	var armor:bool=brute.get_meta("attack")==0.22 and brute.get_node("Body").rotation.z < -0.29
	game.hurt_player(12)
	var hurts:bool=game.hero_voice.stream.resource_path.ends_with("real_grunt.wav") and not game.hero_react("grunt",2)
	var bus:=AudioServer.get_bus_index(&"World SFX")
	var ducked:bool=bus>=0 and AudioServer.get_bus_volume_db(bus)<-13.0 and game.fire_sound.bus==&"World SFX" and game.hero_voice.bus==&"Master" and game.cars[0].horn.bus==&"World SFX"
	game.tick=2.0
	game.hurt_player(65)
	game.update_hero_breath()
	var priority:bool=game.hero_voice.stream.resource_path.ends_with("real_grunt.wav")
	game.tick=3.0
	game.update_hero_breath()
	var low:bool=game.hero_voice.stream.resource_path.ends_with("real_pant.wav") and not game.hero_react("pant")
	var no_dialogue:bool=game.hero_clips.size()==2 and not game.hero_react("ammo",3)
	game.health=70
	game.tick=16.0
	game.update_hero_breath()
	var recovered:bool=game.hero_events.pant==1
	game.end_hero_line()
	await create_timer(0.37).timeout
	var restored:bool=is_zero_approx(AudioServer.get_bus_volume_db(bus))
	var english:bool=game.banner.text.begins_with("WAVE") and game.upgrade_kiosk.action.text=="OPEN UPGRADE SHOP" and game.switch_button.text=="WEAPON"
	var ok:=signs and interrupted and fallen and armor and hurts and low and priority and no_dialogue and recovered and english and ducked and restored
	print("REACTIONS ",ok," directional=",signs," stagger=",interrupted," fall=",fallen," brute=",armor," voice=",hurts and low and no_dialogue," english=",english)
	quit(0 if ok else 1)
