extends Node3D
## Open-world street swarms. Close zombies reuse the game rig, animation and hit volumes.
## Campaign Night District waves stay on night_combat; this manager only runs in the open world.

const OpenWorld:=preload("res://levels/open_world.gd")
const Motion:=preload("res://zombie_motion.gd")
const Timeline:=preload("res://zombie_attack_timeline.gd")
const CLOSE:=22.0
const MID:=55.0
const FAR:=140.0
const CHUNK_RANGE:=96.0

var game:Node3D
var density:=1.0
var actors:Array[Node3D]=[]
var packs:Array[Dictionary]=[]
var crowd:MultiMeshInstance3D
var crowd_mesh:MultiMesh
var noise_at:=Vector3.INF
var noise_left:=0.0
var tick_i:=0
var rng:=RandomNumberGenerator.new()

func configure(g:Node3D)->void:
	game=g
	name="OpenWorldSwarm"
	rng.seed=77113
	density=_read_density()
	_build_crowd()
	_seed_packs()
	set_process(true)

func hear_noise(at:Vector3)->void:
	noise_at=at
	noise_left=4.5

func shootable()->Array[Node3D]:
	var live:Array[Node3D]=[]
	for actor:Node3D in actors:
		if is_instance_valid(actor) and actor.visible and float(actor.get_meta("hp",0))>0:
			live.append(actor)
	return live

func owns(actor:Node3D)->bool:
	return actors.has(actor)

func counts()->Dictionary:
	var close:=0
	var mid:=0
	var far:=0
	var frozen:=0
	for actor:Node3D in actors:
		if not is_instance_valid(actor):
			continue
		match String(actor.get_meta("swarm_lod","close")):
			"close":
				close+=1
			"mid":
				mid+=1
			"far":
				far+=1
			_:
				frozen+=1
	var impostors:=crowd_mesh.instance_count if crowd_mesh!=null else 0
	return {"close":close,"mid":mid,"far":far,"frozen":frozen,"impostors":impostors,"rigs":actors.size(),"density":density}

func hit(actor:Node3D, where:Vector3, damage:int, travel:=Vector3.ZERO)->void:
	if not is_instance_valid(actor) or not actors.has(actor):
		return
	var hp:=int(actor.get_meta("hp"))-damage
	game.blood_hit(actor,where,hp<=0)
	actor.set_meta("hp",hp)
	if hp>0:
		var kind:String=actor.get_meta("kind")
		var recoil:float=0.32 if kind=="brute" else 0.52 if kind=="runner" else 0.47
		actor.set_meta("recoil",recoil)
		if kind!="brute":
			Timeline.cancel(actor)
		Motion.animate(actor,kind,0.0,float(actor.get_meta("attack",-1.0)),recoil,1.0/24.0)
		hear_noise(actor.position)
		return
	Timeline.mark_dead(actor)
	actors.erase(actor)
	game.enemies_downed+=1
	game.zombie_voice(actor,"fall",0.11)
	var fall:=create_tween().bind_node(actor)
	fall.tween_property(actor,"rotation:x",-PI*0.49,0.47)
	fall.tween_property(actor,"position:y",0.26*actor.scale.y,0.47)
	game.collapse_limbs(actor,fall)
	fall.chain().tween_callback(game.spawn_wave_coin.bind(actor.position,10))
	fall.chain().tween_interval(4.0)
	fall.chain().tween_callback(actor.queue_free)
	hear_noise(where)

func _process(dt:float)->void:
	if not is_instance_valid(game) or not is_instance_valid(game.player) or game.get_tree().paused:
		return
	tick_i+=1
	noise_left=maxf(0.0,noise_left-dt)
	_stream_chunks()
	_update_packs(dt)
	_update_actors(dt)
	_update_crowd()

func _read_density()->float:
	var file:=ConfigFile.new()
	if file.load("user://settings.cfg")==OK:
		var value:Variant=file.get_value("controls","horde_density",1.0)
		if value is float or value is int:
			return clampf(float(value),0.5,1.8)
	return 1.0

func _caps()->Dictionary:
	return {
		"close":int(round(16.0*density)),
		"mid":int(round(24.0*density)),
		"impostors":int(round(90.0*density))
	}

func _seed_packs()->void:
	packs.clear()
	var streets:Array[Vector3]=OpenWorld.street_points()
	streets.sort_custom(func(a:Vector3,b:Vector3)->bool:
		return a.distance_to(game.player.position)<b.distance_to(game.player.position)
	)
	var want:=int(round(10.0*density))
	for i in range(mini(want,streets.size())):
		var origin:Vector3=streets[i]
		if origin.distance_to(game.player.position)<8.0 and streets.size()>i+1:
			origin=streets[i+1]
		packs.append({
			"center":origin,
			"goal":_wander_goal(origin),
			"mode":"wander",
			"size":4+int(i%5)
		})

func _stream_chunks()->void:
	var player:Vector3=game.player.position
	var caps:=_caps()
	var close_n:=0
	var mid_n:=0
	for actor:Node3D in actors:
		if not is_instance_valid(actor):
			continue
		var dist:=actor.position.distance_to(player)
		if dist<CLOSE:
			close_n+=1
		elif dist<MID:
			mid_n+=1
	for pack:Dictionary in packs:
		var center:Vector3=pack.center
		if center.distance_to(player)>CHUNK_RANGE:
			continue
		var members:=_pack_members(center)
		var need:int=int(pack.size)-members
		while need>0:
			var offset:=Vector3(rng.randf_range(-3.2,3.2),0.0,rng.randf_range(-3.2,3.2))
			var site:=center+offset
			site=game.constrain_move(site,site)
			if site.distance_to(player)<6.0:
				break
			var dist:=site.distance_to(player)
			if dist<CLOSE and close_n>=int(caps.close):
				break
			if dist>=CLOSE and dist<MID and mid_n>=int(caps.mid):
				break
			if dist>=MID:
				break
			var actor:=_spawn(site)
			if actor.position.distance_to(player)<CLOSE:
				close_n+=1
			else:
				mid_n+=1
			need-=1

func _count_lod(label:String)->int:
	var n:=0
	for actor:Node3D in actors:
		if is_instance_valid(actor) and String(actor.get_meta("swarm_lod",""))==label:
			n+=1
	return n

func _pack_members(center:Vector3)->int:
	var n:=0
	for actor:Node3D in actors:
		if is_instance_valid(actor) and actor.position.distance_to(center)<8.0:
			n+=1
	return n

func _spawn(site:Vector3)->Node3D:
	var actor:=Node3D.new()
	game.add_child(actor)
	actor.position=site
	var roll:=rng.randf()
	var kind:="brute" if roll>0.92 else "runner" if roll>0.68 else "walker"
	actor.scale=Vector3.ONE*(1.54 if kind=="brute" else 0.91 if kind=="runner" else 1.0)
	actor.set_meta("kind",kind)
	actor.set_meta("hp",8 if kind=="brute" else 2 if kind=="runner" else 3)
	actor.set_meta("speed",0.87 if kind=="brute" else 2.52 if kind=="runner" else 1.24)
	actor.set_meta("recoil",0.0)
	actor.set_meta("swing",0.4)
	actor.set_meta("attack",-1.0)
	actor.set_meta("anim_clock",rng.randf()*4.0)
	actor.set_meta("swarm",true)
	actor.set_meta("swarm_lod","close")
	game.character(actor,true,kind)
	actors.append(actor)
	return actor

func _update_packs(dt:float)->void:
	var player:Vector3=game.player.position
	for pack:Dictionary in packs:
		var center:Vector3=pack.center
		if center.distance_to(player)>130.0:
			center=_near_street(player)
			pack.center=center
			pack.goal=_wander_goal(center)
		var hear:=noise_left>0.0 and center.distance_to(noise_at)<42.0
		var near_player:=center.distance_to(player)<28.0
		if hear:
			pack.mode="noise"
			pack.goal=noise_at
		elif near_player:
			pack.mode="hunt"
			pack.goal=player
		else:
			pack.mode="wander"
			var goal:Vector3=pack.goal
			if center.distance_to(goal)<2.4:
				pack.goal=_wander_goal(center)
		var goal:Vector3=pack.goal
		var step:Vector3=(goal-center)
		step.y=0.0
		if step.length()>0.05:
			center+=step.normalized()* (3.4 if pack.mode!="wander" else 1.6)*dt
			center=game.constrain_move(pack.center,center)
		pack.center=center

func _update_actors(dt:float)->void:
	var player:Vector3=game.player.position
	var i:=actors.size()-1
	while i>=0:
		var actor:Node3D=actors[i]
		if not is_instance_valid(actor):
			actors.remove_at(i)
			i-=1
			continue
		var dist:=actor.position.distance_to(player)
		if dist>FAR:
			actor.queue_free()
			actors.remove_at(i)
			i-=1
			continue
		if dist>MID:
			actor.visible=false
			actor.set_meta("swarm_lod","far")
			i-=1
			continue
		var lod:="close" if dist<CLOSE else "mid"
		if lod=="close" and _count_lod("close")>int(_caps().close):
			lod="mid"
		actor.visible=true
		actor.set_meta("swarm_lod",lod)
		if lod=="mid" and tick_i%3!=0:
			i-=1
			continue
		var step_dt:=dt*(3.0 if lod=="mid" else 1.0)
		_steer(actor,step_dt,lod=="close")
		i-=1

func _steer(actor:Node3D, dt:float, full:bool)->void:
	var kind:String=actor.get_meta("kind")
	var recoil:=move_toward(float(actor.get_meta("recoil")),0.0,dt*2.1)
	actor.set_meta("recoil",recoil)
	var to_player:Vector3=game.player.position-actor.position
	var range_to_player:=to_player.length()
	var reach:=1.40 if kind=="brute" else 1.02 if kind=="runner" else 0.92
	var cooldown:=maxf(0.0,float(actor.get_meta("swing"))-dt)
	actor.set_meta("swing",cooldown)
	var attack:=float(actor.get_meta("attack"))
	var stride:=0.0
	var goal:=_goal_for(actor)
	if attack>=0.0:
		var advance:=Timeline.advance(actor,kind,dt)
		if advance.contact and range_to_player<=reach+0.2:
			game.hurt_player(23 if kind=="brute" else 8 if kind=="runner" else 12,actor.global_position)
			if game.health==0:
				game.restart_run()
				return
		if advance.finished:
			actor.set_meta("swing",0.25 if kind=="brute" else 0.14)
	elif range_to_player<=reach and cooldown<=0.0 and recoil<=0.07:
		actor.rotation.y=atan2(to_player.x,to_player.z)
		actor.set_meta("attack",0.0)
		Timeline.begin(actor)
	else:
		var heading:Vector3=(goal-actor.position)
		heading.y=0.0
		if heading.length()>0.08:
			heading=heading.normalized()
			if full:
				heading=_separate(actor,heading)
			var speed:=float(actor.get_meta("speed"))*(1.0 if range_to_player<36.0 or noise_left>0.0 else 0.72)
			var next:Vector3=game.constrain_move(actor.position,actor.position+heading*speed*dt*(0.34 if recoil>0.06 else 1.0))
			actor.position=next
			actor.rotation.y=lerp_angle(actor.rotation.y,atan2(heading.x,heading.z),minf(dt*12.0,1.0))
			stride=0.32 if recoil>0.06 else 1.0
	Motion.animate(actor,kind,stride,float(actor.get_meta("attack")),recoil,dt)

func _goal_for(actor:Node3D)->Vector3:
	var player:Vector3=game.player.position
	if noise_left>0.0 and actor.position.distance_to(noise_at)<42.0:
		return noise_at
	if actor.position.distance_to(player)<30.0:
		return player
	var best:Vector3=actor.position
	var best_d:=INF
	for pack:Dictionary in packs:
		var d:float=actor.position.distance_to(pack.center)
		if d<best_d:
			best_d=d
			best=pack.center
	return best

func _separate(actor:Node3D, heading:Vector3)->Vector3:
	var push:=Vector3.ZERO
	for other:Node3D in actors:
		if other==actor or not is_instance_valid(other) or not other.visible:
			continue
		var gap:=actor.position-other.position
		var distance:=gap.length()
		if distance>0.01 and distance<1.0:
			push+=gap.normalized()*(1.0-distance)*0.64
	return (heading+push).limit_length()

func _near_street(from:Vector3)->Vector3:
	var streets:Array[Vector3]=OpenWorld.street_points()
	var best:=from
	var best_d:=INF
	for site:Vector3 in streets:
		var d:=site.distance_to(from)
		if d>10.0 and d<best_d:
			best_d=d
			best=site
	return best

func _wander_goal(from:Vector3)->Vector3:
	var streets:Array[Vector3]=OpenWorld.street_points()
	if streets.is_empty():
		return from
	return streets[rng.randi_range(0,streets.size()-1)]

func _build_crowd()->void:
	crowd=MultiMeshInstance3D.new()
	crowd.name="SwarmImpostors"
	crowd_mesh=MultiMesh.new()
	crowd_mesh.transform_format=MultiMesh.TRANSFORM_3D
	var mesh:=CapsuleMesh.new()
	mesh.radius=0.28
	mesh.height=1.55
	crowd_mesh.mesh=mesh
	crowd_mesh.instance_count=0
	crowd.multimesh=crowd_mesh
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("#6f8a45")
	mat.roughness=0.86
	crowd.material_override=mat
	crowd.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(crowd)

func _update_crowd()->void:
	var caps:=_caps()
	var player:Vector3=game.player.position
	var points:Array[Vector3]=[]
	for actor:Node3D in actors:
		if is_instance_valid(actor) and String(actor.get_meta("swarm_lod",""))=="far":
			points.append(actor.position)
	for pack:Dictionary in packs:
		var center:Vector3=pack.center
		var dist:=center.distance_to(player)
		if dist<CLOSE or dist>FAR:
			continue
		for n in range(int(pack.size)):
			if points.size()>=int(caps.impostors):
				break
			var wobble:=Vector3(sin(float(n)*1.7+game.tick)*1.6,0.78,cos(float(n)*1.3+game.tick)*1.6)
			points.append(center+wobble)
	crowd_mesh.instance_count=points.size()
	for i in range(points.size()):
		var p:Vector3=points[i]
		crowd_mesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(p.x,0.78,p.z)))
