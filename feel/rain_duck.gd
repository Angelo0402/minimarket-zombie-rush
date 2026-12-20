extends Node
## Rain loop + gunfire duck (bloque4 Feel/Sonido).
## Asset: audio/rain_loop.ogg — "Rain (loopable)" 1.ogg by Ylmir, CC0,
## OpenGameArt, downloaded without login; credit in audio/THIRD_PARTY_AUDIO.txt.
## One shared system: levels come from night_feel_profile rain_preset()
## (night_rain: rain_db -16, duck_db -3). Player sits on the existing
## "World SFX" bus, so the hero-voice duck in main.gd also dips the rain.
## main.gd calls duck() per shot; sustained fire re-arms the hold instead
## of stacking tweens.

const Feel := preload("res://feel/night_feel_profile.gd")
const RAIN_PATH := "res://audio/rain_loop.ogg"
const ATTACK_S := 0.03
const HOLD_S := 0.12
const RELEASE_S := 0.35

var player: AudioStreamPlayer
var base_db := -16.0
var duck_db := -3.0
var duck_count := 0
var _tween: Tween


func _ready() -> void:
	var preset := Feel.rain_preset()
	base_db = float(preset["rain_db"])
	duck_db = float(preset["duck_db"])
	player = AudioStreamPlayer.new()
	player.name = "RainLoop"
	var stream := load(RAIN_PATH) as AudioStreamOggVorbis
	if stream != null:
		stream = stream.duplicate() as AudioStreamOggVorbis
		stream.loop = true
	player.stream = stream
	player.volume_db = base_db
	if AudioServer.get_bus_index(&"World SFX") >= 0:
		player.bus = &"World SFX"
	add_child(player)
	if stream != null:
		player.play()


## Dip the rain under one shot, then recover. Safe to call every round.
func duck() -> void:
	if player == null or duck_db >= 0.0:
		return
	duck_count += 1
	if is_instance_valid(_tween):
		_tween.kill()
	_tween = create_tween().bind_node(self)
	_tween.tween_property(player, "volume_db", base_db + duck_db, ATTACK_S)
	_tween.tween_interval(HOLD_S)
	_tween.tween_property(player, "volume_db", base_db, RELEASE_S) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
