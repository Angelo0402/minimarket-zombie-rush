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

static func read_density(file:ConfigFile=null)->float:
	var saved:=file if file!=null else read()
	var value:Variant=saved.get_value(CONTROLS,"horde_density",1.0)
	if not (value is float or value is int) or not is_finite(float(value)):
		return 1.0
	return clampf(float(value),0.5,1.8)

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
