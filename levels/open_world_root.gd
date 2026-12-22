extends "res://main.gd"
## Open-world-only hooks; older campaign and multiplayer keep the original game script.
const ServiceGate:=preload("res://levels/open_world_paid_gate.gd")
var service_gate:Node

func _ready()->void:
	super._ready()
	if is_open_world_run() and has_node("OpenWorldNorth") and is_instance_valid(ui):
		service_gate=ServiceGate.new()
		service_gate.setup(self)
		for child in get_children():
			if child is WorldEnvironment:
				firehound_weather=HoundWeather.new()
				firehound_weather.setup(self,child.environment)
				break

func _input(e:InputEvent)->void:
	if is_instance_valid(service_gate) and service_gate.handle(e):
		get_viewport().set_input_as_handled()
		return
	super._input(e)

func constrain_move(old:Vector3,target:Vector3)->Vector3:
	if not is_instance_valid(service_gate) or minf(old.x,target.x)>-7.9 or minf(old.z,target.z)>92.0 or maxf(old.z,target.z)<88.5:
		return super.constrain_move(old,target)
	# Sweep each axis in small steps so a long dash cannot tunnel through the locked panel.
	var p:=Vector3(old.x,target.y,old.z)
	var steps:=maxi(1,ceili(Vector2(target.x-old.x,target.z-old.z).length()/.23))
	var delta:=(target-old)/float(steps)
	for i in steps:
		var x:=p+Vector3(delta.x,0,0)
		if not service_gate.blocks_walk(x): p=super.constrain_move(p,x)
		var z:=p+Vector3(0,0,delta.z)
		if not service_gate.blocks_walk(z): p=super.constrain_move(p,z)
	return p

# One solo dog-only round pilot. The same base director owns cap, reward,
# contact timing and wave completion; no secondary list of live enemies.
const HoundArt:=preload("res://dog_round_visual.gd")
const HoundSpawn:=preload("res://levels/open_world_firehound_spawn.gd")
const HoundHit:=preload("res://levels/open_world_firehound_hit.gd")
const HoundWeather:=preload("res://levels/open_world_firehound_weather.gd")
var firehound_weather:Node
const DOG_R5_COUNT:=8

func start_wave()->void:
	if not is_open_world_run() or wave!=5:
		if is_instance_valid(firehound_weather): firehound_weather.finish()
		super.start_wave()
		return
	grenades=2
	wave_queue.clear()
	for i in DOG_R5_COUNT: wave_queue.append("firehound")
	horde_spawned=0
	horde_seen_waits=0
	horde_delay=.55
	wave_delay=-1.0
	groan_cd=.4
	if is_instance_valid(firehound_weather): firehound_weather.begin(wave)
	announce("ROUND 5  •  FIREHOUNDS")

func update_horde(dt:float)->void:
	if not is_open_world_run() or wave!=5:
		super.update_horde(dt)
		return
	if wave_queue.is_empty(): return
	horde_delay=maxf(0.,horde_delay-dt)
	if horde_delay>0. or wave_actors.size()>=HORDE_CAP: return
	var site:=HoundSpawn.select(self)
	if not site.is_finite():
		horde_delay=.35
		return
	var actor:=Node3D.new()
	actor.name="Firehound"
	add_child(actor)
	actor.position=site
	# Runner owns authoritative chase and exactly-one 8 HP contact timeline.
	actor.set_meta("kind","runner")
	actor.set_meta("firehound",true)
	actor.set_meta("hp",4)
	actor.set_meta("speed",2.52)
	actor.set_meta("recoil",0.)
	actor.set_meta("swing",.38)
	actor.set_meta("attack",-1.)
	actor.set_meta("anim_clock",float(horde_spawned)*1.64)
	actor.set_meta("alarm_slot",horde_spawned)
	actor.add_child(HoundArt.build())
	actor.rotation.y=atan2(player.position.x-site.x,player.position.z-site.z)
	wave_actors.append(actor)
	horde_spawned+=1
	wave_queue.pop_front()
	horde_delay=HORDE_PACKET_DELAY

func process_wave(dt:float)->void:
	if is_instance_valid(firehound_weather):
		if wave==5 and wave_queue.is_empty() and wave_actors.is_empty():
			firehound_weather.finish()
		firehound_weather.tick(dt)
	super.process_wave(dt)

func zombie_voice(actor:Node3D,event:String,delay:=0.0)->void:
	if not is_instance_valid(actor) or actor.has_meta("firehound"): return
	super.zombie_voice(actor,event,delay)

func collapse_limbs(fallen:Node3D,fall:Tween)->void:
	if not fallen.has_meta("firehound"):
		super.collapse_limbs(fallen,fall)

func blood_hit(actor:Node3D,where:Vector3,lethal:bool)->void:
	super.blood_hit(actor,where,lethal)
	if actor.has_meta("firehound"):
		var stain:=actor.get_node_or_null("HitStain") as Node3D
		if stain: stain.hide()

func nearest_contact(a:Vector3,b:Vector3,solid_only:=false)->Dictionary:
	if solid_only or not is_open_world_run() or wave!=5:
		return super.nearest_contact(a,b,solid_only)
	var contact:=super.nearest_contact(a,b,true)
	var segment:=b-a
	var d2:=segment.length_squared()
	if d2<0.000001: return contact
	var margin:=CONTACT_TIE_DISTANCE/sqrt(d2)
	for actor in wave_actors:
		if not is_instance_valid(actor) or not actor.has_meta("firehound"): continue
		var hit:Variant=HoundHit.intersect(actor,a,b)
		if hit is Vector3:
			var t:float=(hit-a).dot(segment)/d2
			if t<float(contact.t)-(margin if contact.kind!=0 and contact.kind!=2 else 0.):
				contact={"point":hit,"kind":2,"t":t,"actor":actor}
	return contact
