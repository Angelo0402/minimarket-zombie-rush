extends RefCounted
## Independent local cosmetic preference: no Ready, wallet, transport or
## campaign data. Invalid/partial files mean no explicit lobby selection.
const Session=preload("res://coop/coop_session.gd")
const PATH:="user://lobby_look.cfg"
const SECTION:="appearance"

static func read()->Dictionary:
	var file:=ConfigFile.new()
	if file.load(PATH)!=OK or not file.has_section_key(SECTION,"character") or not file.has_section_key(SECTION,"preset"):
		return {}
	var character:Variant=file.get_value(SECTION,"character",null)
	var preset:Variant=file.get_value(SECTION,"preset",null)
	if not character is String or not preset is int:
		return {}
	if not Session.valid_character(character) or not Session.valid_preset(preset):
		return {}
	return {"character":character,"preset":preset}

static func save(character:String,preset:int)->Error:
	if not Session.valid_character(character) or not Session.valid_preset(preset):
		return ERR_INVALID_PARAMETER
	var file:=ConfigFile.new()
	file.set_value(SECTION,"character",character)
	file.set_value(SECTION,"preset",preset)
	return file.save(PATH)
