extends RefCounted
## Debug observation of the real hosted D1 Wave 1 roster only. The held
## campaign never processes AI, contact, inventory, wallets or round advance.
const Ground:=preload("res://zombie_ground_entry.gd")
const VariantSkin:=preload("res://zombie_variant_skin.gd")
const CAP:=5
const ROUND:=1
const ROUND_TWO:=2
const ROUND_ONE_TOTAL:=4
const ROUND_TWO_TOTAL:=6
const MAX_ACTOR_ID:=ROUND_ONE_TOTAL+ROUND_TWO_TOTAL
const ROUND_THREE:=3
const ROUND_THREE_TOTAL:=8
const ROUND_THREE_MAX_ID:=MAX_ACTOR_ID+ROUND_THREE_TOTAL
const ROUND_FOUR:=4
const ROUND_FOUR_TOTAL:=8
const ROUND_FOUR_MAX_ID:=ROUND_THREE_MAX_ID+ROUND_FOUR_TOTAL
const ROUND_FIVE:=5
const DogSchedule:=preload("res://levels/d1_dog_round.gd")
const ROUND_FIVE_TOTAL:int=DogSchedule.TOTAL_BY_ROUND[ROUND_FIVE]
const ROUND_FIVE_MAX_ID:=ROUND_FOUR_MAX_ID+ROUND_FIVE_TOTAL
const DogVisual:=preload("res://dog_round_visual.gd")
const TICK_SECONDS:=0.10
const KINDS:=["walker","runner","brute","dog"]
const VARIANTS:=["","female","male","depot","runner"]

static func start_host(game:Node3D,round_index:=ROUND)->bool:
	if not is_instance_valid(game) or game.scene_file_path!="res://main.tscn" or not game.dev_entry_built or game.process_mode!=Node.PROCESS_MODE_DISABLED or not (round_index in [ROUND,ROUND_TWO,ROUND_THREE,ROUND_FOUR,ROUND_FIVE]) or game.wave!=maxi(ROUND,round_index-1) or not game.wave_actors.is_empty() or not game.wave_queue.is_empty():
		return false
	game.wave=round_index
	game.start_wave()
	game.banner.hide()
	if round_index==ROUND_FIVE:
		return game.wave_actors.is_empty() and game.wave_queue.size()==ROUND_FIVE_TOTAL and game.wave_queue.all(func(kind:String)->bool: return kind=="dog")
	return game.wave_actors.size()>0 and game.wave_actors.size()<=CAP and (round_index<ROUND_THREE or game.wave_actors.size()+game.wave_queue.size()==(ROUND_FOUR_TOTAL if round_index==ROUND_FOUR else ROUND_THREE_TOTAL))

static func advance_host(game:Node3D,dt:float,threat_step:=Callable())->void:
	var safe:=clampf(dt,0.0,0.05)
	game.update_horde(safe)
	if game.wave==ROUND_FIVE:
		game.dog_round.tick(safe)
	game.banner.hide()
	for actor:Node3D in game.wave_actors:
		if not is_instance_valid(actor):
			continue
		var entering:=Ground.step(actor,safe)
		if not entering and threat_step.is_valid():
			threat_step.call(actor,safe)
		_pose(game,actor,safe)

static func gather(game:Node3D,known:Dictionary,include_hp:=false,include_threat:=false)->Array[Dictionary]:
	var result:Array[Dictionary]=[]
	for actor:Node3D in game.wave_actors:
		if not is_instance_valid(actor) or result.size()>=CAP:
			continue
		var instance:=actor.get_instance_id()
		if not known.has(instance):
			known[instance]=known.size()+1
			actor.set_meta(&"wave_visual_id",int(known[instance]))
		var holder:=actor.get_node_or_null("QuaterniusZombieVisual")
		var variant:=String(holder.get_meta(&"variant","")) if holder!=null else ""
		var row:Dictionary={"id":int(known[instance]),"kind":String(actor.get_meta("kind","")), "variant":variant,"position":actor.position,"yaw":actor.rotation.y,"entry":float(actor.get_meta(Ground.META,-1.0))}
		if include_hp:
			row.hp=int(actor.get_meta(&"hp",0))
		if include_threat:
			row.attack=float(actor.get_meta("attack",-1.0))
			row.stride=float(actor.get_meta(&"wave_threat_stride",0.0))
		result.append(row)
	return result

static func valid_row(row:Dictionary)->bool:
	var id:Variant=row.get("id")
	var kind:Variant=row.get("kind")
	var variant:Variant=row.get("variant")
	var p:Variant=row.get("position")
	var yaw:Variant=row.get("yaw")
	var entry:Variant=row.get("entry")
	if not id is int or id<1 or id>ROUND_FIVE_MAX_ID or not kind is String or not kind in KINDS or not variant is String or not variant in VARIANTS or not p is Vector3 or not p.is_finite() or absf(p.y)>0.01 or absf(p.x)>24.0 or p.z<-8.0 or p.z>81.0 or not yaw is float or not is_finite(yaw) or absf(yaw)>PI+0.001 or not entry is float or not is_finite(entry) or (entry!=-1.0 and (entry<0.0 or entry>=Ground.DURATION)):
		return false
	if kind=="dog":
		return variant.is_empty() and entry==-1.0
	if variant=="runner":
		return kind=="runner"
	return variant.is_empty() or kind=="walker"

static func build_mirror(game:Node3D,row:Dictionary)->Node3D:
	if not valid_row(row) or not game.dev_entry_built:
		return null
	var actor:=Node3D.new()
	actor.name="WaveVisualMirror%d"%int(row.id)
	actor.set_meta(&"wave_visual_id",int(row.id))
	actor.set_meta(&"kind",String(row.kind))
	actor.set_meta(&"wave_visual_variant",String(row.variant))
	actor.set_meta(&"wave_visual_only",true)
	actor.position=row.position
	actor.rotation.y=float(row.yaw)
	var kind:=String(row.kind)
	actor.scale=Vector3.ONE*(1.54 if kind=="brute" else 0.91 if kind=="runner" else 1.0)
	game.add_child(actor)
	if kind=="dog":
		actor.add_child(DogVisual.build())
	else:
		game.character(actor,true,kind)
	if not String(row.variant).is_empty():
		VariantSkin.install(actor,StringName(row.variant))
	apply_mirror(game,actor,row,0.0)
	return actor

static func apply_mirror(game:Node3D,actor:Node3D,row:Dictionary,dt:float)->void:
	actor.position=row.position
	actor.rotation.y=float(row.yaw)
	if row.has("hp"):
		actor.set_meta(&"wave_visual_hp",int(row.hp))
	if row.has("attack"):
		actor.set_meta("attack",float(row.attack))
		actor.set_meta(&"wave_threat_stride",float(row.stride))
	var progress:=float(row.entry)
	if progress>=0.0:
		actor.set_meta(Ground.META,progress)
		Ground._apply_sink(actor,progress)
	elif actor.has_meta(Ground.META):
		actor.remove_meta(Ground.META)
		Ground._apply_sink(actor,Ground.DURATION)
	_pose(game,actor,dt)

static func _pose(game:Node3D,actor:Node3D,dt:float)->void:
	if not actor.has_meta(Ground.META):
		game.animate_wave_visual(actor,String(actor.get_meta("kind","walker")),float(actor.get_meta(&"wave_threat_stride",0.0)),float(actor.get_meta("attack",-1.0)),0.0,dt)
	var rig:=actor.get_node_or_null("CharacterSkeleton") as Skeleton3D
	if rig!=null:
		rig.call("_process",dt)
	var skin:=actor.get_node_or_null("QuaterniusZombieVisual")
	if skin!=null:
		skin.call("_process",dt)
