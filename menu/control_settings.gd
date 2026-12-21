extends RefCounted
## Single persistence source for menu/pause settings (user://settings.cfg).
## Every value here is applied somewhere real: look sensitivity + invert in
## main.gd, music volume in menu/title.gd, sound volume on the Master bus,
## render scale on the viewport (Galaxy perf lever). No dead sliders.

const SETTINGS_PATH:="user://settings.cfg"
const CONTROLS:="controls"

const DEFAULT_SENSITIVITY:=1.0
const DEFAULT_MUSIC_VOLUME:=0.7
const DEFAULT_SOUND_VOLUME:=1.0
const DEFAULT_RENDER_SCALE:=1.0
# Quality presets: label -> viewport scaling_3d_scale.
const RENDER_SCALES:=[0.7,0.85,1.0]
const RENDER_SCALE_LABELS:=["LOW 70%","BALANCED 85%","HIGH 100%"]

static func read()->ConfigFile:
	var file:=ConfigFile.new()
	file.load(SETTINGS_PATH)
	return file

static func _read_float(file:ConfigFile,key:String,fallback:float,lo:float,hi:float)->float:
	var value:Variant=file.get_value(CONTROLS,key,fallback)
	if not (value is float or value is int) or not is_finite(float(value)):
		return fallback
	return clampf(float(value),lo,hi)

static func read_sensitivity(file:ConfigFile)->float:
	return _read_float(file,"look_sensitivity",DEFAULT_SENSITIVITY,0.25,3.0)

static func read_invert(file:ConfigFile,key:String)->bool:
	var value:Variant=file.get_value(CONTROLS,key,false)
	return bool(value) if value is bool else false

static func read_music_volume(file:ConfigFile)->float:
	return _read_float(file,"music_volume",DEFAULT_MUSIC_VOLUME,0.0,1.0)

static func read_sound_volume(file:ConfigFile)->float:
	return _read_float(file,"sound_volume",DEFAULT_SOUND_VOLUME,0.0,1.0)

## Snapped to the nearest quality preset so the UI cycle and the applied
## value can never disagree.
static func read_render_scale(file:ConfigFile)->float:
	var value:=_read_float(file,"render_scale",DEFAULT_RENDER_SCALE,0.6,1.0)
	var best:float=RENDER_SCALES[RENDER_SCALES.size()-1]
	var best_dist:=INF
	for preset in RENDER_SCALES:
		var dist:=absf(value-float(preset))
		if dist<best_dist:
			best_dist=dist
			best=float(preset)
	return best

static func render_scale_index(value:float)->int:
	for i in RENDER_SCALES.size():
		if is_equal_approx(float(RENDER_SCALES[i]),value):
			return i
	return RENDER_SCALES.size()-1

static func save_value(key:String,value:Variant)->Error:
	var file:=read()
	file.set_value(CONTROLS,key,value)
	return file.save(SETTINGS_PATH)

static func reset_defaults()->Error:
	var file:=read()
	file.set_value(CONTROLS,"look_sensitivity",DEFAULT_SENSITIVITY)
	file.set_value(CONTROLS,"invert_look_x",false)
	file.set_value(CONTROLS,"invert_look_y",false)
	file.set_value(CONTROLS,"music_volume",DEFAULT_MUSIC_VOLUME)
	file.set_value(CONTROLS,"sound_volume",DEFAULT_SOUND_VOLUME)
	file.set_value(CONTROLS,"render_scale",DEFAULT_RENDER_SCALE)
	return file.save(SETTINGS_PATH)

## Master bus carries music + world SFX (main.gd routes its world bus into
## Master), so this is the real overall sound level in menu and match.
static func apply_sound_volume(value:float)->void:
	var bus:=AudioServer.get_bus_index("Master")
	if bus<0:
		return
	var v:=clampf(value,0.0,1.0)
	AudioServer.set_bus_mute(bus,v<=0.001)
	AudioServer.set_bus_volume_db(bus,-60.0 if v<=0.001 else linear_to_db(v))

static func apply_render_scale(viewport:Viewport,value:float)->void:
	if viewport!=null:
		viewport.scaling_3d_scale=clampf(value,0.6,1.0)

## Boot path (title menu): apply persisted sound + quality before play.
static func apply_saved(viewport:Viewport)->void:
	var file:=read()
	apply_sound_volume(read_sound_volume(file))
	apply_render_scale(viewport,read_render_scale(file))
