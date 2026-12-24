extends RefCounted

const SETTINGS_PATH:="user://settings.cfg"
const CONTROLS:="controls"

static func read()->ConfigFile:
	var file:=ConfigFile.new()
	file.load(SETTINGS_PATH)
	return file

static func read_top_down(saved:ConfigFile=null)->bool:
	var file:=saved if saved!=null else read()
	var value:Variant=file.get_value(CONTROLS,"top_down",true)
	return bool(value) if value is bool else true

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

static func save_value(key:String,value:Variant)->Error:
	var file:=read()
	file.set_value(CONTROLS,key,value)
	return file.save(SETTINGS_PATH)
