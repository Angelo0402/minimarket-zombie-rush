extends RefCounted
## Visual-only override after native motion; keep actor, animation pivots and AI alive.
static func equip(actor:Node3D)->void:
	for path in ["LegL","LegR","CharacterSkeleton/Visual_Leg_L","CharacterSkeleton/Visual_Leg_R"]:
		var limb:=actor.get_node_or_null(path) as Node3D
		if limb: limb.hide()
	actor.set_meta(&"crawler_art_pos",actor.position)
	actor.set_meta(&"crawler_art_phase",0.0)
	pose(actor)

static func pose(actor:Node3D)->void:
	var here:=actor.position
	var prev:Vector3=actor.get_meta(&"crawler_art_pos",here)
	var d:=Vector2(here.x-prev.x,here.z-prev.z).length()
	var phase:=float(actor.get_meta(&"crawler_art_phase",0.0))
	if d<0.4: phase=fmod(phase+d*TAU/0.85,TAU)
	actor.set_meta(&"crawler_art_pos",here)
	actor.set_meta(&"crawler_art_phase",phase)
	var reach:=sin(phase)
	var attack:=float(actor.get_meta("attack",-1.0))
	var swipe:=smoothstep(.13,.40,attack)*(1.-smoothstep(.47,.75,attack))
	var body:=actor.get_node("Body") as Node3D
	body.position=Vector3(0.018*reach,0.05,-0.91+swipe*0.07)
	body.rotation=Vector3(1.23,0.055*reach,0.04*reach)
	var head:=body.get_node("Head") as Node3D
	head.rotation=Vector3(-0.97,reach*0.065,0)
	var left:=body.get_node("ArmL") as Node3D
	var right:=body.get_node("ArmR") as Node3D
	left.rotation=Vector3(-2.00+0.55*reach,0,-0.16)
	right.rotation=Vector3(-2.00-0.55*reach-swipe*.55,0,0.16)
