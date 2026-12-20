extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var g = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	g.set_process(false)
	await process_frame
	var gun_audio: AudioStream=g.fire_sound.stream
	var rifle_audio: AudioStream=g.rifle_sound.stream
	var ok:=gun_audio!=null and rifle_audio!=null and gun_audio.resource_path.ends_with("pistol_recorded.wav") and rifle_audio.resource_path.ends_with("rifle_recorded.wav") and gun_audio.get_length()>0.2 and rifle_audio.get_length()>0.3
	var zombie: Node3D=g.wave_actors[0]
	g.impact_pixels(Vector3(5,1,10),false)
	ok=ok and g.blood_hits==0
	g.hit_wave_enemy(zombie,zombie.position+Vector3.UP,1)
	ok=ok and g.blood_hits==1 and zombie.has_node("HitStain") and g.wave_actors.has(zombie)
	g.hit_wave_enemy(zombie,zombie.position+Vector3.UP,2)
	await create_timer(0.54).timeout
	ok=ok and g.blood_hits==2 and not g.wave_actors.has(zombie) and g.blood_marks.size()==1 and g.drops.size()==1 and zombie.rotation.x < -1.4
	print("PASS: distinct recorded pistol/rifle, red impact, wall sparks untouched, stain and coin after zombie falls" if ok else "FAIL: sound or blood")
	quit(0 if ok else 1)
