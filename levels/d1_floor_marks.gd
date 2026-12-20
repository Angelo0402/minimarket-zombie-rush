extends MultiMeshInstance3D
## One batched cosmetic D1 floor layer shared by ordinary death stains and
## living crawler trails. A full slot range rejects resets, not existing marks.
const TRAIL_CAP:=20
const DEATH_CAP:=12
const CAP:=TRAIL_CAP+DEATH_CAP
const GROUND_Y:=0.023
const TRAIL_INTERVAL:=0.60
const MAX_SAMPLE_TRAVEL:=0.55
const FADE:=6.0
const TRAIL_HOLD:=4.0
const DEATH_HOLD:=8.0
const COVER:=preload("res://levels/enemy_cover_navigation.gd")
const ShaderSource:=preload("res://shaders/d1_floor_mark.gdshader")
var slots:Array[Dictionary]=[]
var trail_count:=0
var death_count:=0

func _ready()->void:
	name="D1FloorMarks"
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_colors=true
	var shape:=PlaneMesh.new()
	shape.size=Vector2.ONE
	batch.mesh=shape
	batch.instance_count=CAP
	batch.custom_aabb=AABB(Vector3(-26,-0.05,-10),Vector3(46,0.2,93))
	multimesh=batch
	var finish:=ShaderMaterial.new()
	finish.shader=ShaderSource
	material_override=finish
	for i in CAP:
		slots.append({})
		_hide_slot(i)

func _hide_slot(i:int)->void:
	multimesh.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ZERO),Vector3.ZERO))
	multimesh.set_instance_color(i,Color.TRANSPARENT)

func _process(dt:float)->void:
	for i in CAP:
		var mark:=slots[i]
		if mark.is_empty():
			continue
		mark.age=float(mark.age)+dt
		var hold:=TRAIL_HOLD if mark.type==&"trail" else DEATH_HOLD
		var opacity:=1.0-smoothstep(hold,hold+FADE,float(mark.age))
		if opacity<=0.0:
			if mark.type==&"trail":
				trail_count-=1
			else:
				death_count-=1
			slots[i]={}
			_hide_slot(i)
			continue
		if not is_equal_approx(opacity,float(mark.opacity)):
			mark.opacity=opacity
			var tint:Color=mark.tint
			tint.a*=opacity
			multimesh.set_instance_color(i,tint)

func add_death(origin:Vector3)->bool:
	return _place(origin+Vector3(0,0,-0.10),0.36,&"death")

func sample_crawl(game:Node3D,actor:Node3D,before:Vector3,after:Vector3)->void:
	var delta:=Vector2(after.x-before.x,after.z-before.z)
	var distance:=delta.length()
	if distance<=0.00001:
		return
	# Ignore discontinuities; current crawler speed preserves substep path.
	if distance>MAX_SAMPLE_TRAVEL:
		actor.set_meta(&"crawler_trail_rest",0.0)
		return
	var remainder:=float(actor.get_meta(&"crawler_trail_rest",0.0))
	if remainder+distance<TRAIL_INTERVAL:
		actor.set_meta(&"crawler_trail_rest",remainder+distance)
		return
	actor.set_meta(&"crawler_trail_rest",fposmod(remainder+distance,TRAIL_INTERVAL))
	var sample:=before.lerp(after,clampf((TRAIL_INTERVAL-remainder)/distance,0.0,1.0))
	if not COVER.first_solid(game,before,sample).has_volume():
		_place(sample,atan2(delta.x,delta.y),&"trail",actor.get_instance_id())

func _place(origin:Vector3,yaw:float,kind:StringName,source_id:=0)->bool:
	if not origin.is_finite():
		return false
	var trail:=kind==&"trail"
	var from:=0 if trail else TRAIL_CAP
	var to:=TRAIL_CAP if trail else CAP
	for i in range(from,to):
		if not slots[i].is_empty():
			continue
		var pos:=Vector3(origin.x,GROUND_Y+0.0001*float(i),origin.z)
		var tint:=Color(0.24,0.046,0.069,0.62) if trail else Color(0.31,0.045,0.066,0.76)
		var size:=Vector3(0.27,1.0,0.61) if trail else Vector3(0.98,1.0,0.71)
		multimesh.set_instance_transform(i,Transform3D(Basis(Vector3.UP,yaw).scaled_local(size),pos))
		multimesh.set_instance_color(i,tint)
		slots[i]={"type":kind,"source_id":source_id,"origin":pos,"age":0.0,"opacity":1.0,"tint":tint}
		if trail:
			trail_count+=1
		else:
			death_count+=1
		return true
	return false
