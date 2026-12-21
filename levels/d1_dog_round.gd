extends Node3D
## Solo campaign dog encounter schedule. Existing game owns queue/actors and combat.
const Schedule := preload("res://levels/d1_survival.gd")
const MIXED_FROM := 16
const MIXED_DOGS := 2
const START_DELAY := 0.85
const STEP_DELAY := 0.52
const BLAST_RADIUS := 1.85
const HIT_BOX := AABB(Vector3(-0.36,0.04,-0.80),Vector3(0.72,1.02,1.80))
const SITES:Array[Vector3] = [
	Vector3(-4.4,0,11.0),Vector3(4.4,0,11.0),Vector3(-4.6,0,19.0),
	Vector3(4.6,0,19.0),Vector3(-10.4,0,21.0),Vector3(10.45,0,30.85),
	Vector3(-10.45,0,30.85),Vector3(0,0,18.5),Vector3(0.0,0,-4.0),
	Vector3(2.8,0,4.2),Vector3(-3.4,0,4.2)
]
var game:Node3D
var active:=false
var fog_phase:=0.0 # Linear transition clock; presentation is eased separately.
var fog_amount:=0.0
var alarm_count:=0
var defeated:=0
var scheduled_total:=0
var active_round:=0
var environment:Environment
var old_enabled:=false
var old_density:=0.0
var old_light:=Color.WHITE
var alarm:AudioStreamPlayer

func setup(host:Node3D, world:Environment) -> void:
	game=host
	environment=world
	name="D1DogRound"
	host.add_child(self)
	alarm=AudioStreamPlayer.new()
	alarm.volume_db=-12.0
	alarm.stream=_alarm_stream()
	add_child(alarm)

static func total_for(round_no:int) -> int:
	return Schedule.total(round_no) if round_no in Schedule.DOG_ROUNDS else 0

func begin(round_no:int) -> void:
	var amount:=total_for(round_no)
	if active or amount==0:
		return
	active=true
	active_round=round_no
	scheduled_total=amount
	defeated=0
	if fog_phase<=0.0:
		old_enabled=environment.fog_enabled
		old_density=environment.fog_density
		old_light=environment.fog_light_color
	alarm_count+=1
	if game.get("dev_entry_built")==true:
		alarm.process_mode=Node.PROCESS_MODE_ALWAYS # Only audio is released in the held rehearsal.
	alarm.play()

func finish() -> void:
	active=false

func tick(dt:float) -> void:
	if not active and fog_phase<=0.0:
		return
	fog_phase=move_toward(fog_phase,1.0 if active else 0.0,maxf(0.0,dt)/(0.8 if active else 5.0))
	fog_amount=smoothstep(0.0,1.0,fog_phase)
	environment.fog_enabled=old_enabled or fog_amount>0.0
	environment.fog_density=lerpf(old_density if old_enabled else 0.0,0.038,fog_amount) if fog_amount>0.0 else old_density
	environment.fog_light_color=old_light.lerp(Color("#49526a"),fog_amount)

func spawn_site() -> Vector3:
	for j in SITES.size():
		var site:=SITES[(int(game.horde_spawned)*3+j)%SITES.size()]
		if site.distance_to(game.player.position)<7.0 or not game.horde_site_clear(site):
			continue
		var camera:Camera3D=game.camera
		var probe:=site+Vector3.UP*0.62
		if not is_instance_valid(camera) or camera.is_position_behind(probe):
			return site
		var viewport_rect:=camera.get_viewport().get_visible_rect().grow(24.0)
		if not viewport_rect.has_point(camera.unproject_position(probe)) or not _line_clear(camera.global_position,probe):
			return site
	return Vector3.INF

func _line_clear(a:Vector3,b:Vector3) -> bool:
	return int(game.nearest_contact(a,b,true).kind)==0

## When exiting the store, first clear the inside edge of the facade,
## align to the legal doorway, and remain aligned until clear outside.
static func store_exit_waypoint(from:Vector3,goal:Vector3,door_plane:float)->Vector3:
	var inner := door_plane-0.73
	var outer := door_plane+0.72
	if goal.z<=door_plane or from.z>=outer-0.08:
		return Vector3.INF
	if from.z>door_plane and absf(from.x)>0.80:
		return Vector3.INF
	if absf(from.x)>0.60:
		if from.z>inner+0.07:
			return Vector3(from.x,from.y,inner)
		return Vector3(0.0,from.y,inner)
	return Vector3(0.0,from.y,outer)

static func intersect(actor:Node3D, from:Vector3,to:Vector3) -> Variant:
	var local_a:=actor.to_local(from)
	var local_b:=actor.to_local(to)
	if HIT_BOX.has_point(local_a):
		return from
	var hit:Variant=HIT_BOX.intersects_segment(local_a,local_b)
	return actor.to_global(hit) if hit is Vector3 else null

static func _alarm_stream() -> AudioStreamWAV:
	var audio:=AudioStreamWAV.new()
	audio.format=AudioStreamWAV.FORMAT_16_BITS
	audio.mix_rate=16000
	var data:=PackedByteArray()
	var count:=17600
	data.resize(count*2)
	var phase:=0.0
	for i in count:
		var t:=float(i)/float(count)
		var gate:=smoothstep(0.0,0.06,t)*(1.0-smoothstep(0.65,1.0,t))
		phase+=TAU*lerpf(145.0,88.0,t)/float(audio.mix_rate)
		var sample:=sin(phase)*0.61+sin(phase*0.49)*0.25
		data.encode_s16(i*2,roundi(sample*gate*19000.0))
	audio.data=data
	return audio
