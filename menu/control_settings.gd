extends RefCounted

const SETTINGS_PATH:="user://settings.cfg"
const CONTROLS:="controls"

static func read()->ConfigFile:
	var file:=ConfigFile.new()
	file.load(SETTINGS_PATH)
	return file

static func read_sensitivity(file:ConfigFile)->float:
	var value:Variant=file.get_value(CONTROLS,"look_sensitivity",1.0)
	if not (value is float or value is int) or not is_finite(float(value)):
		return 1.0
	return clampf(float(value),0.25,3.0)

static func read_invert(file:ConfigFile,key:String)->bool:
	var value:Variant=file.get_value(CONTROLS,key,false)
	return bool(value) if value is bool else false

static func read_music_volume(file:ConfigFile)->float:
	var value:Variant=file.get_value(CONTROLS,"music_volume",0.7)
	if not (value is float or value is int) or not is_finite(float(value)):
		return 0.7
	return clampf(float(value),0.0,1.0)

static func save_value(key:String,value:Variant)->Error:
	var file:=read()
	file.set_value(CONTROLS,key,value)
	return file.save(SETTINGS_PATH)


static func read_render_scale(file: ConfigFile) -> float:
	var value: Variant = file.get_value(CONTROLS, "render_scale", 1.0)
	if (value is float or value is int) and is_equal_approx(float(value), 0.75):
		return 0.75
	return 1.0


const VISUAL_PROFILES := ["performance", "balanced", "quality"]

static func normalize_visual_profile(value: Variant) -> String:
	if value is String and VISUAL_PROFILES.has(value):
		return value
	return "balanced"

static func read_visual_profile(file: ConfigFile) -> String:
	return normalize_visual_profile(file.get_value("graphics", "visual_profile", "balanced"))

static func save_visual_profile(value: String) -> Error:
	if not VISUAL_PROFILES.has(value):
		return ERR_INVALID_PARAMETER
	var file := read()
	file.set_value("graphics", "visual_profile", value)
	return file.save(SETTINGS_PATH)
