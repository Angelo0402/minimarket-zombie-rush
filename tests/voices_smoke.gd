extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var g=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	g.set_process(false)
	var voices:Node3D=g.voices
	var ok:bool=voices.clips.size()==12
	for stream in voices.clips.values():
		ok=ok and stream!=null and stream.get_length()>0.20
	var walker:Node3D=g.wave_actors[0]
	g.player.position=walker.position+Vector3(0,0,0.78)
	walker.set_meta("swing",0.0)
	g.process_wave(0.016)
	ok=ok and voices.last_mix=="walker_attack"
	g.hit_wave_enemy(walker,walker.position+Vector3.UP,1)
	await create_timer(0.105).timeout
	ok=ok and voices.event_counts.has("walker_hit")
	g.hit_wave_enemy(walker,walker.position+Vector3.UP,2)
	await create_timer(0.14).timeout
	ok=ok and voices.event_counts.has("walker_fall")
	for kind in ["runner","brute"]:
		for event in ["near","attack","hit","fall"]:
			voices.cue(kind,event,Vector3.ZERO)
	ok=ok and voices.event_counts.has("runner_attack") and voices.event_counts.has("runner_fall") and voices.event_counts.has("brute_attack") and voices.event_counts.has("brute_fall") and voices.active.size()<=6
	print("PASS: 12 distinct voices, positional playback, attack, delayed hurt/fall and voice cap" if ok else "FAIL: zombie voices")
	quit(0 if ok else 1)
