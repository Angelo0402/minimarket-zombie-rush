extends Node
## Night ambient music + dog-round alarm + boss sting (bloque6 Feel/Sonido,
## bloque8 completo). All three clips are 100% original procedural
## synthesis, no samples and no third-party audio:
## tools/make_bloque6_audio.py regenerates them.
##   audio/night_ambient_loop.ogg — 32 s Dm pad/pluck/wind loop, seamless.
##   audio/dog_alarm.wav  — foghorn pulse + three howls + growl-bark tail.
##   audio/boss_sting.wav — sub impacts + dissonant cluster + heartbeat.
## One shared system, same pattern as feel/rain_duck.gd: players on the
## existing "World SFX" bus when present. Bloque8 completo wiring:
##   ambient autoplay in the main loop (Minimarket Street wave_mode +
##   Night District), fade-in, campaign districts sting/alarm only;
##   dynamic intensity by phase (active -13, dogs/mixed -11, boss -10.5);
##   dogs 5/10/15 AND mixed 20+ alarm, boss 11/22/33 sting;
##   duck under shots (-2), hurt (-3), grenade blast (-5);
##   round cleared swell back, player down deep dip / revived restore,
##   set_ambient_enabled() fade for menu/pause. Audio only, no letters.

const AMBIENT_PATH := "res://audio/night_ambient_loop.ogg"
const DOG_PATH := "res://audio/dog_alarm.wav"
const BOSS_PATH := "res://audio/boss_sting.wav"

const AMBIENT_DB := -13.0
const DOG_DB := -5.0
const BOSS_DB := -4.0
const SHOT_DUCK_DB := -2.0
const EVENT_DIP_DB := -6.0
const DOWN_DIP_DB := -8.0
const FADE_IN_S := 2.5

var ambient: AudioStreamPlayer
var dog: AudioStreamPlayer
var boss: AudioStreamPlayer
var autoplay_ambient := true # false in campaign: sting/alarm only
var dog_count := 0
var boss_count := 0
var duck_count := 0
var last_phase := ""
var _base_db := AMBIENT_DB # dynamic intensity target by phase
var _downed := false
var _tween: Tween
var _last_event_msec := -10000


func _ready() -> void:
	ambient = _make_player(AMBIENT_PATH, -30.0, true)
	dog = _make_player(DOG_PATH, DOG_DB, false)
	boss = _make_player(BOSS_PATH, BOSS_DB, false)
	if autoplay_ambient and ambient.stream != null:
		ambient.play()
		_animate_ambient(_base_db, FADE_IN_S, 0.0, 0.1)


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


func intensity_db() -> float:
	return _base_db


## Round-director hook, every phase: "dogs" (5/10/15) and "mixed" (20+,
## hounds in the horde) alarm, "boss" (11/22/33) sting, "active"/"break"
## only reset intensity. Safe to call on every round start.
func on_round_started(phase: String) -> void:
	last_phase = phase
	match phase:
		"dogs", "mixed":
			_base_db = AMBIENT_DB + 2.0
			play_dog_alarm()
		"boss":
			_base_db = AMBIENT_DB + 2.5
			play_boss_sting()
		_:
			_base_db = AMBIENT_DB
			if not _downed:
				_animate_ambient(_base_db, 0.6, 0.0, 0.1)


## Round cleared / break: cancel any dip, swell back to calm intensity.
func on_round_cleared() -> void:
	last_phase = "break"
	_base_db = AMBIENT_DB
	if not _downed:
		_animate_ambient(_base_db, 0.8, 0.0, 0.1)


## Endless revive/down: music sinks while downed, restores on revive.
func on_player_down() -> void:
	_downed = true
	_animate_ambient(_base_db + DOWN_DIP_DB, 0.25, 3600.0, 0.1)


func on_player_revived() -> void:
	_downed = false
	_animate_ambient(_base_db, 0.8, 0.0, 0.1)


## Menu/pause gate: fade ambient out and stop, or fade back in.
func set_ambient_enabled(on: bool) -> void:
	if ambient == null or ambient.stream == null:
		return
	if on:
		if not ambient.playing:
			ambient.volume_db = -30.0
			ambient.play()
		_animate_ambient(_base_db + (DOWN_DIP_DB if _downed else 0.0), 1.2, 0.0, 0.1)
	elif ambient.playing:
		if is_instance_valid(_tween):
			_tween.kill()
		_tween = create_tween().bind_node(self)
		_tween.tween_property(ambient, "volume_db", -30.0, 0.6)
		_tween.tween_callback(ambient.stop)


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


## Dip the music under combat, then recover to the phase intensity.
## amount_db: shot -2 (default), hurt -3, grenade blast -5. Sustained
## fire re-arms instead of stacking; an event dip/down owns the volume.
func duck(amount_db := SHOT_DUCK_DB) -> void:
	if ambient == null or _downed:
		return
	if ambient.volume_db < _base_db + EVENT_DIP_DB + 0.5:
		return  # an event dip owns the volume right now
	duck_count += 1
	_animate_ambient(_base_db + amount_db, 0.03, 0.12, 0.35)


func _event_gate() -> bool:
	# One alarm/sting at a time; replays inside 1 s are the same event.
	var now := Time.get_ticks_msec()
	if now - _last_event_msec < 1000:
		return false
	_last_event_msec = now
	return true


func _dip_ambient(hold_s: float) -> void:
	if _downed:
		return
	_animate_ambient(_base_db + EVENT_DIP_DB, 0.08, hold_s, 0.8)


func _animate_ambient(target_db: float, attack_s: float, hold_s: float, release_s: float) -> void:
	if ambient == null:
		return
	if is_instance_valid(_tween):
		_tween.kill()
	_tween = create_tween().bind_node(self)
	_tween.tween_property(ambient, "volume_db", target_db, attack_s)
	if hold_s > 0.0:
		_tween.tween_interval(hold_s)
		_tween.tween_property(ambient, "volume_db", _base_db, release_s) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
