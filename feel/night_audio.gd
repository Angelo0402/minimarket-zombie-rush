extends Node
## Night ambient music + dog-round alarm + boss sting (bloque6 Feel/Sonido).
## All three clips are 100% original procedural synthesis, no samples and no
## third-party audio: tools/make_bloque6_audio.py regenerates them.
##   audio/night_ambient_loop.ogg — 32 s Dm pad/pluck/wind loop, seamless
##     (frequencies quantized to whole cycles over the loop; seam step well
##     under the inner sample step). Sits under the rain loop.
##   audio/dog_alarm.wav  — foghorn pulse + three howls + growl-bark tail.
##   audio/boss_sting.wav — sub impacts + dissonant cluster + heartbeat.
## One shared system, same pattern as feel/rain_duck.gd: players on the
## existing "World SFX" bus when present, ambient ducks under gunfire and
## dips while an alarm/sting plays, then recovers. No big letters, audio only.
##
## Wiring (main.gd, next to RainDuck):
##   night_audio = NightAudio.new(); add_child(night_audio)
##   per shot, beside rain_duck.duck(): night_audio.duck()
##   round start (coop/round_director.gd start_round result):
##     night_audio.on_round_started(result["phase"])  # "dogs" | "boss"
##   campaign rooftop boss spawn: night_audio.play_boss_sting()

const AMBIENT_PATH := "res://audio/night_ambient_loop.ogg"
const DOG_PATH := "res://audio/dog_alarm.wav"
const BOSS_PATH := "res://audio/boss_sting.wav"

const AMBIENT_DB := -13.0
const DOG_DB := -5.0
const BOSS_DB := -4.0
const SHOT_DUCK_DB := -2.0
const EVENT_DIP_DB := -6.0

var ambient: AudioStreamPlayer
var dog: AudioStreamPlayer
var boss: AudioStreamPlayer
var autoplay_ambient := true # false in campaign: sting/alarm only
var dog_count := 0
var boss_count := 0
var duck_count := 0
var _tween: Tween
var _last_event_msec := -10000


func _ready() -> void:
	ambient = _make_player(AMBIENT_PATH, AMBIENT_DB, true)
	dog = _make_player(DOG_PATH, DOG_DB, false)
	boss = _make_player(BOSS_PATH, BOSS_DB, false)
	if autoplay_ambient and ambient.stream != null:
		ambient.play()


func _make_player(path: String, db: float, loop: bool) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = path.get_file().get_basename()
	var stream := load(path) as AudioStream
	if loop and stream is AudioStreamOggVorbis:
		stream = stream.duplicate() as AudioStreamOggVorbis
		(stream as AudioStreamOggVorbis).loop = true
	p.stream = stream
	p.volume_db = db
	if AudioServer.get_bus_index(&"World SFX") >= 0:
		p.bus = &"World SFX"
	add_child(p)
	return p


## Round-director hook: phase "dogs" (rounds 5/10/15) or "boss" (round 11).
func on_round_started(phase: String) -> void:
	if phase == "dogs":
		play_dog_alarm()
	elif phase == "boss":
		play_boss_sting()


func play_dog_alarm() -> void:
	if not _event_gate():
		return
	dog_count += 1
	_dip_ambient(4.2)
	if dog.stream != null:
		dog.play()


func play_boss_sting() -> void:
	if not _event_gate():
		return
	boss_count += 1
	_dip_ambient(4.5)
	if boss.stream != null:
		boss.play()


## Dip the music under one shot, then recover. Safe to call every round,
## beside rain_duck.duck(). Sustained fire re-arms instead of stacking.
func duck() -> void:
	if ambient == null or ambient.volume_db < AMBIENT_DB + EVENT_DIP_DB + 0.5:
		return  # an event dip owns the volume right now
	duck_count += 1
	_animate_ambient(AMBIENT_DB + SHOT_DUCK_DB, 0.03, 0.12, 0.35)


func _event_gate() -> bool:
	# One alarm/sting at a time; replays inside 1 s are the same event.
	var now := Time.get_ticks_msec()
	if now - _last_event_msec < 1000:
		return false
	_last_event_msec = now
	return true


func _dip_ambient(hold_s: float) -> void:
	_animate_ambient(AMBIENT_DB + EVENT_DIP_DB, 0.08, hold_s, 0.8)


func _animate_ambient(target_db: float, attack_s: float, hold_s: float, release_s: float) -> void:
	if ambient == null:
		return
	if is_instance_valid(_tween):
		_tween.kill()
	_tween = create_tween().bind_node(self)
	_tween.tween_property(ambient, "volume_db", target_db, attack_s)
	_tween.tween_interval(hold_s)
	_tween.tween_property(ambient, "volume_db", AMBIENT_DB, release_s) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
