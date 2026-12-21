extends Node3D
## Presentation socket for a future sector-aware enemy. No AI, triggers or collision.
const LOCAL_CENTER := Vector3(0.0, 0.0, -8.5)
const CUTOUT_SIZE := Vector2(1.36,1.50)
const OPEN_ANGLE := -1.50
const TRAVEL_TIME := 0.52
var _pivot:Node3D
var _motion:Tween
var _opening:=false

static func build(landing:Node3D)->Node3D:
	var existing:=landing.get_node_or_null("ArcadeServiceHatch") as Node3D
	if existing: return existing
	var hatch:=Node3D.new()
	hatch.set_script(load("res://levels/open_world_arcade_hatch.gd"))
	hatch.name="ArcadeServiceHatch"
	hatch.position=LOCAL_CENTER
	landing.add_child(hatch)
	hatch.call("_build_meshes")
	return hatch

func spawn_anchor()->Vector3:
	return to_global(Vector3(0,-1.25,0))

func walkout_anchor()->Vector3:
	return to_global(Vector3(0,0,1.10))

func open_lid()->void:
	_move_lid(true)

func fold_lid()->void:
	_move_lid(false)

func reset_closed()->void:
	if _motion and _motion.is_valid(): _motion.kill()
	_opening=false
	_pivot.rotation.x=0.0

func _move_lid(opening:bool)->void:
	if _opening==opening: return
	_opening=opening
	if _motion and _motion.is_valid(): _motion.kill()
	var goal:=OPEN_ANGLE if opening else 0.0
	var duration:=absf(goal-_pivot.rotation.x)/absf(OPEN_ANGLE)*TRAVEL_TIME
	_motion=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_motion.tween_property(_pivot,"rotation:x",goal,maxf(duration,0.01))

static func _batch(parent:Node3D,label:String,shape:Mesh,parts:Array)->void:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=shape
	mm.instance_count=parts.size()
	for i in parts.size():
		var part:Array=parts[i]
		mm.set_instance_transform(i,Transform3D(Basis.from_scale(part[1]),part[0]))
		mm.set_instance_color(i,part[2])
	var visual:=MultiMeshInstance3D.new()
	visual.name=label
	visual.multimesh=mm
	visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(visual)

func _build_meshes()->void:
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.metallic=0.28
	mat.roughness=0.68
	var cube:=BoxMesh.new()
	cube.material=mat
	var trim:=Color("#72828b")
	var iron:=Color("#333e48")
	var dark:=Color("#161b22")
	var brass:=Color("#c69950")
	# A shallow lined shaft sits beneath the rectangular cut in the visual floor.
	# Surface movement remains unchanged: there is no physical drop or new collider.
	var base:Array=[[Vector3(0,-1.70,0),Vector3(1.36,.08,1.50),dark]]
	for side in [-1.0,1.0]:
		base.append([Vector3(side*.68,-.84,0),Vector3(.040,1.68,1.50),iron])
		base.append([Vector3(0,-.84,side*.75),Vector3(1.36,1.68,.040),dark])
		base.append([Vector3(side*.68,.000,0),Vector3(.055,.016,1.55),trim])
		base.append([Vector3(0,.000,side*.75),Vector3(1.31,.016,.055),trim])
		base.append([Vector3(side*.42,.009,-.73),Vector3(.23,.055,.11),iron])
	for i in 3:
		base.append([Vector3(0,-.32-.39*i,-.67),Vector3(.55,.045,.085),trim])
	_batch(self,"FrameAndHinges",cube,base)
	_pivot=Node3D.new()
	_pivot.name="LidHinge"
	_pivot.position=Vector3(0,-.0115,-.73)
	add_child(_pivot)
	var plate:Array=[[Vector3(0,0,.73),Vector3(1.33,.043,1.45),iron]]
	# Pressed tread, latch and warning tabs read from both ends of the aisle.
	for i in 6:
		plate.append([Vector3(0,.028,.18+.186*i),Vector3(.91,.014,.045),trim])
	plate.append([Vector3(0,.029,1.31),Vector3(.27,.018,.105),dark])
	for side in [-1.0,1.0]:
		plate.append([Vector3(side*.55,.028,1.25),Vector3(.09,.016,.22),brass])
	_batch(_pivot,"OpaqueLidAndTread",cube,plate)
