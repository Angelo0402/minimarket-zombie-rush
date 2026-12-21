extends SceneTree
## Night feel PRUEBA: procedural sting/rain streams, lobby fade overlay,
## rain only in the night district on the existing bus, flinch intact.
const NightFeel := preload("res://night_feel.gd")

func _initialize() -> void:
	call_deferred("run")

func peak(stream: AudioStreamWAV) -> float:
	var best := 0.0
	for i in range(0, stream.data.size() - 1, 2):
		best = maxf(best, absf(float(stream.data.decode_s16(i)) / 32767.0))
	return best

func run() -> void:
	var checks: Array[bool] = []
	var sting := NightFeel.make_sting_stream()
	checks.append(sting.get_length() > 0.8 and sting.get_length() < 1.0)
	checks.append(peak(sting) > 0.2 and peak(sting) < 0.95)
	var rain := NightFeel.make_rain_stream()
	checks.append(rain.loop_mode == AudioStreamWAV.LOOP_FORWARD and rain.loop_end > 0)
	checks.append(rain.get_length() > 2.9 and rain.get_length() < 3.1)
	checks.append(peak(rain) > 0.05 and peak(rain) < 0.95)
	# Loop seam step no larger than the largest natural adjacent step.
	var seam := absf(float(rain.data.decode_s16(0) - rain.data.decode_s16(rain.data.size() - 2)) / 32767.0)
	var max_step := 0.0
	for i in range(2, rain.data.size() - 1, 2):
		max_step = maxf(max_step, absf(float(rain.data.decode_s16(i) - rain.data.decode_s16(i - 2)) / 32767.0))
	checks.append(seam <= max_step)
	# Fade overlay: in to near-black with sting, out to freed.
	var feel = NightFeel.new()
	root.add_child(feel)
	feel.fade_in_sting()
	await create_timer(0.5).timeout
	checks.append(is_instance_valid(feel.rect) and feel.rect.color.a > 0.7)
	checks.append(is_instance_valid(feel.sting_player) and feel.sting_player.stream != null)
	feel.fade_out()
	await create_timer(0.8).timeout
	checks.append(not is_instance_valid(feel))
	# Night district: rain playing on World SFX, existing audio intact.
	var g = (load("res://levels/night_district.tscn") as PackedScene).instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	checks.append(is_instance_valid(g.night_rain) and g.night_rain.playing)
	checks.append(is_instance_valid(g.night_rain) and String(g.night_rain.bus) == "World SFX")
	checks.append(is_instance_valid(g.fire_sound) and is_instance_valid(g.coin_sound))
	# Flinch (existing system) still snaps the body on a hit.
	var before: int = g.flinch_count
	g.flinch(g.player.global_position + Vector3(0, 0, -2), 20)
	var body: Node3D = g.player.get_node_or_null("Body")
	checks.append(g.flinch_count == before + 1)
	checks.append(body != null and body.rotation.length() > 0.01)
	print("NIGHTFEEL ", checks)
	quit(0 if not checks.has(false) else 1)
