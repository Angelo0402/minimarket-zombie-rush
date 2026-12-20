extends RefCounted
## HP only. Each kind retains its base through opening rounds, then gains
## one integer step at auditable intervals up to the planned round 100.
const LAST_SCALING_ROUND:=100
const PROFILE:={
	"walker": Vector2i(6,8),
	"runner": Vector2i(6,8),
	"brute": Vector2i(8,6),
	"dog": Vector2i(10,5),
}

static func spawn_hp(kind:String,round_index:int,base:int)->int:
	if not PROFILE.has(kind):
		return base # Bosses/crawlers and unrecognized special modes keep owned HP.
	var stages:Vector2i=PROFILE[kind]
	var index:=clampi(round_index,1,LAST_SCALING_ROUND)
	if index<stages.x:
		return base
	return base+1+floori(float(index-stages.x)/float(stages.y))
