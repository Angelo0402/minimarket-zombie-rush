extends RefCounted
## Appearance is independent of campaign checkpoints and never owns inventory.
const PATH:="user://wardrobe.cfg"
const SLOTS:Array[String]=["top","head","pants","shoes","glasses"]
const NAMES:Array[String]=["Top","Headwear","Pants","Shoes","Glasses"]
const OPTIONS:Dictionary={
	"top":["Hoodie","Work Jacket","T-Shirt"],
	"head":["Baseball Cap","Beanie","No Hat"],
	"pants":["Jeans","Cargo Pants","Work Pants"],
	"shoes":["High Tops","Work Boots","Trainers"],
	"glasses":["None","Square Shades","Round Frames"]
}
const DEFAULT_COLORS:Dictionary={"top":"#222e3c","head":"#a67a3c","pants":"#3e516d","shoes":"#c46953","glasses":"#7ccbc9"}

static func defaults()->Dictionary:
	var state:Dictionary={"manual":false,"styles":{},"colors":{}}
	for slot:String in SLOTS:
		state.styles[slot]=0
		state.colors[slot]=Color(DEFAULT_COLORS[slot])
	return state

static func read()->Dictionary:
	var state:=defaults()
	var file:=ConfigFile.new()
	if file.load(PATH)!=OK:
		return state
	var manual:Variant=file.get_value("wardrobe","manual",false)
	state.manual=manual if manual is bool else false
	for slot:String in SLOTS:
		var style:Variant=file.get_value(slot,"style",0)
		var color:Variant=file.get_value(slot,"color",state.colors[slot])
		if style is int:
			state.styles[slot]=clampi(style,0,OPTIONS[slot].size()-1)
		if color is Color and is_finite(color.r) and is_finite(color.g) and is_finite(color.b):
			state.colors[slot]=Color(clampf(color.r,0.0,1.0),clampf(color.g,0.0,1.0),clampf(color.b,0.0,1.0))
	return state

static func save(state:Dictionary)->Error:
	var file:=ConfigFile.new()
	file.set_value("wardrobe","manual",bool(state.manual))
	for slot:String in SLOTS:
		file.set_value(slot,"style",int(state.styles[slot]))
		file.set_value(slot,"color",state.colors[slot])
	return file.save(PATH)
