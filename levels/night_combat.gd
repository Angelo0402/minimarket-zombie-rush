extends Node3D
## District-local horde, streak and arc state; player progression uses the campaign loader.
const MAX_ACTIVE:=16
const MOBILE_FLOOR:=8
const APPROACH_SECTORS:=8
const CROWD_RADIUS:=11.5
const EARLY_PRESSURE_GAP:=0.52
const THIN_PRESSURE_GAP:=0.35
const BLOCKED_RETRY_GAP:=0.16
const OPENERS:=10
const ELITE_ORDINALS:=[20,40,60]
const ELITE_MULTIPLIER:=3
const ELITE_COINS:=40
const ELITE_SCALE:=1.75
const COMBO_SECONDS:=3.4
const AIM_RANGE:=9.5
const CHAIN_RANGE:=3.9
const MAX_CHAIN:=5
# Four compact approach pockets around the covers; each site still passes
# player clearance, traversability, actor spacing and solid tests.
const SITES:Array[Vector3]=[
	Vector3(-2.0,0,8.9),Vector3(0.0,0,10.2),Vector3(-1.7,0,12.6),Vector3(-4.3,0,11.1),
	Vector3(2.35,0,8.0),Vector3(4.3,0,11.6),Vector3(1.9,0,12.5),Vector3(6.25,0,8.8),
	Vector3(0,0,4.7),Vector3(-4.4,0,5.9),Vector3(-6.25,0,9.4),Vector3(-6.2,0,2.0),
	Vector3(4.4,0,4.6),Vector3(6.2,0,2.4),Vector3(2.8,0,-3.4),Vector3(6.3,0,-4.2),
	Vector3(-3.1,0,-3.9),Vector3(0,0,-0.7),Vector3(-6.3,0,-4.0),Vector3(-6.3,0,16.0),
	Vector3(6.3,0,16.0),Vector3(-4.7,0,18.8),Vector3(4.7,0,18.8)
]
var score:=0
var combo:=0
var peak_combo:=0
var combo_left:=0.0
var charge:=3
var max_charge:=6
var last_arc_hits:=0
var cooldown:=0.0
var kills:=0
# Counts successful releases in this attempt; never persisted to a checkpoint.
var released:=0
var last_release_sector:=-1
var live_budget:=MAX_ACTIVE
var budget_cool:=0.0
var frame_ms:=16.0
var arc_material:StandardMaterial3D
var core_material:StandardMaterial3D
var beam_mesh:=BoxMesh.new()

func tick(dt:float)->void:
	combo_left=maxf(0.0,combo_left-dt)
	if combo_left==0.0:
		combo=0
	cooldown=maxf(0.0,cooldown-dt)
	note_frame(dt)

func note_frame(dt:float)->void:
	# Headless smokes and desktop stay at the full cap. Android eases the
	# live count down when a frame stays over 18.5 ms, and the queue keeps the rest.
	if DisplayServer.get_name()=="headless" or OS.get_name()!="Android":
		return
	frame_ms=lerpf(frame_ms,dt*1000.0,0.12)
	consider_budget(frame_ms,dt)

func consider_budget(ms:float,dt:float)->void:
	budget_cool=maxf(0.0,budget_cool-dt)
	if budget_cool>0.0:
		return
	if ms>18.5 and live_budget>MOBILE_FLOOR:
		live_budget-=1
		budget_cool=0.55
	elif ms<16.9 and live_budget<MAX_ACTIVE: # 60Hz frame=16.67ms, restore reachable
		live_budget+=1
		budget_cool=0.55

func record_kill(value:int)->void:
	combo+=1
	peak_combo=maxi(peak_combo,combo)
	combo_left=COMBO_SECONDS
	score+=value*10*combo
	kills+=1
	if kills%3==0:
		charge=mini(max_charge,charge+1)

func sight_clear(g:Node3D,a:Vector3,b:Vector3)->bool:
	for bounds:AABB in g.map_boxes:
		if bounds.intersects_segment(a,b)!=null:
			return false
	for car:Dictionary in g.cars:
		if (car.volume as AABB).intersects_segment(a,b)!=null:
			return false
	return true

static func approach_sector(rel:Vector3)->int:
	return posmod(floori((atan2(rel.z,rel.x)+PI/float(APPROACH_SECTORS))/TAU*APPROACH_SECTORS),APPROACH_SECTORS)

func spawn_position(g:Node3D)->Vector3:
	# Favor safe, underused angles around the player's actual position. No
	# off-map fallback: if all sectors are blocked, retry without consuming
	# an ordinal, and never move existing enemies to make artificial pressure.
	var center:Vector3=g.player.position
	var pressure:PackedFloat32Array=PackedFloat32Array()
	pressure.resize(APPROACH_SECTORS)
	for actor:Node3D in g.wave_actors:
		var offset:=actor.position-center
		var gap:=offset.length()
		if gap<=CROWD_RADIUS:
			var sector:=approach_sector(offset)
			var weight:=lerpf(1.8,0.65,gap/CROWD_RADIUS)
			pressure[sector]+=weight
			pressure[posmod(sector-1,APPROACH_SECTORS)]+=weight*0.37
			pressure[(sector+1)%APPROACH_SECTORS]+=weight*0.37
	var best:=Vector3.INF
	var best_cost:=INF
	for j in range(SITES.size()):
		var site:Vector3=SITES[(g.horde_spawned*5+j)%SITES.size()]
		if not g.horde_site_clear(site):
			continue
		var offset:=site-center
		var sector:=approach_sector(offset)
		var gap:=offset.length()
		# Mild preference for arrivals already within the playable pocket,
		# while the recently used lane loses to a plausible new flank.
		var cost:=pressure[sector]+minf(absf(gap-7.4)*0.20,2.2)+float(j)*0.018
		if last_release_sector>=0:
			var d:=absi(sector-last_release_sector)
			d=mini(d,APPROACH_SECTORS-d)
			cost+=1.4 if d==0 else 0.42 if d==1 else 0.0
		if cost<best_cost:
			best_cost=cost
			best=site
	return best

func start_horde(g:Node3D)->void:
	g.horde_spawned=0
	g.horde_delay=0.55
	g.wave_queue.clear()
	var count:int=18+(g.wave-1)*6
	for i in range(count):
		g.wave_queue.append("brute" if (i+3)%11==0 else "runner" if (i+g.wave)%4==0 else "walker")
	for i in range(OPENERS):
		if not release_one(g):
			break
	g.wave_delay=-1.0
	g.groan_cd=0.42
	g.announce("NIGHT DISTRICT  •  WAVE %d / 3" % g.wave,1.55)

func release_one(g:Node3D)->bool:
	if g.wave_actors.size()>=live_budget or g.wave_queue.is_empty():
		return false
	var site:=spawn_position(g)
	if not site.is_finite():
		return false
	var kind:String=g.wave_queue.pop_front()
	var ordinal:=released+1
	var elite:=ELITE_ORDINALS.has(ordinal)
	g.spawn_wave_actor("brute" if elite else kind,site,g.horde_spawned%MAX_ACTIVE)
	var actor:Node3D=g.wave_actors.back()
	released=ordinal
	last_release_sector=approach_sector(site-g.player.position)
	actor.set_meta(&"night_spawn_ordinal",ordinal)
	if elite:
		equip_elite(g,actor)
	return true

func equip_elite(g:Node3D,actor:Node3D)->void:
	actor.set_meta(&"night_elite",true)
	actor.set_meta("hp",int(g.WALKER_HP)*ELITE_MULTIPLIER)
	actor.scale=Vector3.ONE*ELITE_SCALE
	var badge:=Label3D.new()
	badge.name="EliteBadge"
	badge.text="" # Angelo: elite = size/color, no letters
	badge.position=Vector3(0,2.08,0)
	badge.font_size=44
	badge.pixel_size=0.0075
	badge.outline_size=8
	badge.modulate=Color("#ffd479")
	badge.outline_modulate=Color("#291400")
	badge.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	actor.add_child(badge)

func reinforce(g:Node3D,dt:float)->void:
	if g.wave_actors.size()>=live_budget or g.wave_queue.is_empty():
		return
	g.horde_delay=maxf(0.0,g.horde_delay-dt)
	if g.horde_delay<=0.0:
		var lead:=release_one(g)
		# Reinforce in pairs, not a line of equally timed lone actors.
		if lead:
			release_one(g)
		g.horde_delay=(THIN_PRESSURE_GAP if g.wave_actors.size()<10 else EARLY_PRESSURE_GAP) if lead else BLOCKED_RETRY_GAP

func arc_target(g:Node3D,a:Vector3,heading:Vector3,seen:Array[Node3D])->Node3D:
	var best:Node3D=null
	var best_dist:=INF
	for target:Node3D in g.wave_actors:
		if not is_instance_valid(target) or seen.has(target):
			continue
		var b:=target.position+Vector3.UP*0.95
		var delta:=Vector3(b.x-a.x,0.0,b.z-a.z)
		var dist:=delta.length()
		if dist>(AIM_RANGE if seen.is_empty() else CHAIN_RANGE) or dist<0.1:
			continue
		var aim:=heading.dot(delta/dist)
		if seen.is_empty() and aim<0.88:
			continue
		var weight:=dist+(1.0-aim)*4.0 if seen.is_empty() else dist
		if weight<best_dist and sight_clear(g,a,b):
			best_dist=weight
			best=target
	return best

func discharge(g:Node3D)->bool:
	if charge<=0 or cooldown>0.0 or g.health<=0 or g.wave_cleared:
		return false
	var from:Vector3=g.player.position+Vector3.UP*0.95
	var direction:=Vector3.FORWARD.rotated(Vector3.UP,g.yaw)
	var seen:Array[Node3D]=[]
	last_arc_hits=0
	for i in range(MAX_CHAIN):
		var target:=arc_target(g,from,direction,seen)
		if not is_instance_valid(target):
			break
		if seen.is_empty():
			charge-=1
			cooldown=0.48
			var flash:OmniLight3D=g.lamp(from,Color("#59a9ff"),1.45,5.4)
			var fade:=create_tween().bind_node(flash)
			fade.tween_property(flash,"light_energy",0.0,0.16)
			fade.tween_callback(flash.queue_free)
		seen.append(target)
		var to:=target.position+Vector3.UP*0.95
		draw_arc(from,to,i)
		g.hit_wave_enemy(target,to,4 if i==0 else 3,to-from)
		from=to
	last_arc_hits=seen.size()
	return last_arc_hits>0

func draw_arc(a:Vector3,b:Vector3,branch:int)->void:
	if arc_material==null:
		arc_material=StandardMaterial3D.new()
		arc_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		arc_material.albedo_color=Color("#137eff")
		core_material=arc_material.duplicate()
		core_material.albedo_color=Color("#abedff")
	var arc:=Node3D.new()
	add_child(arc)
	var heading:=(b-a).normalized()
	var across:=Vector3(-heading.z,0.0,heading.x)
	var prev:=a
	var edge:=make_batch(arc,arc_material)
	var core:=make_batch(arc,core_material)
	for i in range(1,8):
		var progress:=float(i)/7.0
		var next:=a.lerp(b,progress)
		next+=across*sin(float(i*12+branch*31))*sin(PI*progress)*0.31
		next.y+=cos(float(i*7+branch*6))*sin(PI*progress)*0.25
		var gap:=maxf(0.025,prev.distance_to(next))
		var look:=Basis.looking_at((next-prev).normalized())
		var middle:=(prev+next)*0.5
		edge.set_instance_transform(i-1,Transform3D(look*Basis.from_scale(Vector3(0.088,0.089,gap+0.04)),middle))
		core.set_instance_transform(i-1,Transform3D(look*Basis.from_scale(Vector3(0.053,0.053,gap+0.05)),middle+Vector3.UP*0.035))
		prev=next
	var life:=create_tween().bind_node(arc)
	life.tween_interval(0.16)
	life.tween_callback(arc.queue_free)

func make_batch(arc:Node3D,surface:Material)->MultiMesh:
	var multimesh:=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.mesh=beam_mesh
	multimesh.instance_count=7
	var visuals:=MultiMeshInstance3D.new()
	visuals.multimesh=multimesh
	visuals.material_override=surface
	visuals.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arc.add_child(visuals)
	return multimesh
