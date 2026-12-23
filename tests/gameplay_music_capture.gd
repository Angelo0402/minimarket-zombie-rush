extends SceneTree
## Capture six seconds of the actual game mixer. Run without --fixed-fps.
func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("Supply output WAV path after --")
		quit(1)
		return
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var game := current_scene
	var deadline := Time.get_ticks_msec() + 45000
	while game.intro_playing and Time.get_ticks_msec() < deadline:
		await process_frame
	var p := game.get_node_or_null("GameplayMusic") as AudioStreamPlayer
	if game.intro_playing or p == null or not p.playing or not is_equal_approx(p.volume_db,-20.0):
		push_error("Gameplay or requested music gain not active")
		quit(1)
		return
	var master := AudioServer.get_bus_index("Master")
	var fx := AudioEffectCapture.new()
	fx.buffer_length = 2.0
	var slot := AudioServer.get_bus_effect_count(master)
	AudioServer.add_bus_effect(master,fx)
	var rate := roundi(AudioServer.get_mix_rate())
	var frames := 6 * rate
	var pcm := PackedByteArray()
	pcm.resize(frames * 4)
	var n := 0
	var nz := 0
	var energy := 0.0
	var initial_pos := p.get_playback_position()
	deadline = Time.get_ticks_msec() + 15000
	while n < frames and Time.get_ticks_msec() < deadline:
		await process_frame
		var count := mini(frames - n, fx.get_frames_available())
		if count <= 0: continue
		for s in fx.get_buffer(count):
			var l := clampi(roundi(s.x * 32767.0),-32768,32767)
			var r := clampi(roundi(s.y * 32767.0),-32768,32767)
			pcm.encode_s16(n*4,l)
			pcm.encode_s16(n*4+2,r)
			if l != 0 or r != 0: nz += 1
			energy += s.length_squared()
			n += 1
	AudioServer.remove_bus_effect(master,slot)
	if n != frames or nz == 0 or not p.playing or fx.get_discarded_frames() != 0:
		push_error("Master capture failed: frames=%d audible=%d discarded=%d" % [n,nz,fx.get_discarded_frames()])
		quit(1)
		return
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.stereo = true
	wav.mix_rate = rate
	wav.data = pcm
	var save_result := wav.save_to_wav(args[0])
	print("GAMEPLAY_MASTER duration=6s frames=",n," rate=",rate," nonzero_frames=",nz," rms=",sqrt(energy/(2*n))," volume_db=",p.volume_db," playing=",p.playing," position=",initial_pos,"->",p.get_playback_position()," save=",save_result)
	quit(0 if save_result == OK else 1)
