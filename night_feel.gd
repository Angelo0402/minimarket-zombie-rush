extends CanvasLayer
## Night feel (PRUEBA): procedural lobby->match fade + sting and looped
## rain ambience. No audio assets, no new bus: sting rides Master in the
## lobby, rain rides the caller's existing bus so ducking still applies.
## One shared system; flinch itself stays in main.gd (already shipped).

const MIX_RATE := 22050
var rect: ColorRect
var sting_player: AudioStreamPlayer

static func _encode(samples: PackedFloat32Array) -> PackedByteArray:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	return data

static func _wav(samples: PackedFloat32Array, looped: bool) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = _encode(samples)
	if looped:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = samples.size()
	return stream

## Low minor hit (A1/E2/A2/E3) with a short noise tick, ~0.9 s decay.
static func make_sting_stream() -> AudioStreamWAV:
	var frames := int(MIX_RATE * 0.9)
	var samples := PackedFloat32Array()
	samples.resize(frames)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1917
	var freqs := [55.0, 82.41, 110.0, 164.81]
	var gains := [0.55, 0.34, 0.26, 0.12]
	for i in frames:
		var t := float(i) / MIX_RATE
		var env := exp(-t * 4.2) * minf(t / 0.008, 1.0)
		var v := 0.0
		for k in freqs.size():
			v += gains[k] * sin(TAU * freqs[k] * t)
		if t < 0.08:
			v += rng.randf_range(-1.0, 1.0) * 0.16 * (1.0 - t / 0.08)
		samples[i] = v * env * 0.72
	return _wav(samples, false)

## 3 s low-passed noise, ends crossfaded so the loop seam is inaudible.
static func make_rain_stream() -> AudioStreamWAV:
	var frames := MIX_RATE * 3
	var fade := MIX_RATE / 4
	var raw := PackedFloat32Array()
	raw.resize(frames + fade)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var lp := 0.0
	for i in raw.size():
		var t := float(i) / MIX_RATE
		lp += 0.16 * (rng.randf_range(-1.0, 1.0) - lp)
		raw[i] = lp * (0.82 + 0.18 * sin(TAU * 0.23 * t))
	# Fold the extra tail over the head: sample 0 becomes the natural
	# successor of the last sample, so the loop wraps without a click.
	var samples := PackedFloat32Array()
	samples.resize(frames)
	var peak := 0.001
	for i in frames:
		samples[i] = raw[i]
		if i < fade:
			var w := float(i) / float(fade)
			samples[i] = raw[i] * w + raw[frames + i] * (1.0 - w)
		peak = maxf(peak, absf(samples[i]))
	for i in frames:
		samples[i] *= 0.5 / peak
	return _wav(samples, true)

## Looped rain on an existing bus, faded in under the current ambience.
static func start_rain(parent: Node, bus: StringName, target_db := -30.0) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = "NightRain"
	player.stream = make_rain_stream()
	player.bus = bus
	player.volume_db = target_db - 16.0
	parent.add_child(player)
	player.play()
	var tween := player.create_tween().bind_node(player)
	tween.tween_property(player, "volume_db", target_db, 2.5)
	return player

func _ready() -> void:
	layer = 90
	rect = ColorRect.new()
	rect.name = "NightFeelFade"
	rect.color = Color(0.01, 0.015, 0.04, 0.0)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

## Fade to near-black while the sting lands; caller loads under it.
func fade_in_sting() -> void:
	if rect == null:
		_ready()
	sting_player = AudioStreamPlayer.new()
	sting_player.name = "NightSting"
	sting_player.stream = make_sting_stream()
	sting_player.volume_db = -9.0
	add_child(sting_player)
	sting_player.play()
	var tween := create_tween().bind_node(rect)
	tween.tween_property(rect, "color:a", 0.88, 0.32)

## Reveal the match, then remove the overlay entirely.
func fade_out() -> void:
	if rect == null:
		queue_free()
		return
	var tween := create_tween().bind_node(rect)
	tween.tween_property(rect, "color:a", 0.0, 0.55)
	tween.tween_callback(queue_free)
