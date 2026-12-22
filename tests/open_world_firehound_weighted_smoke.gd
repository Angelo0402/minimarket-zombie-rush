extends "res://tests/open_world_endless_title_smoke.gd"

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	while g.intro_playing: await process_frame
	var hud=g.night_hud
	for i in range(1,5):
		if g.wave!=i or not await clear_round():
			quit(1)
			return
		g.process_wave(g.wave_delay+.01)
	var budget:bool=g.wave==5 and g.wave_queue.size()+g.wave_actors.size()==8
	var weather=g.firehound_weather
	var alarm:bool=is_instance_valid(weather) and weather.active and weather.active_round==5 and weather.alarm_count==1
	weather.tick(.8)
	var fog_ok:bool=weather.environment.fog_enabled and is_equal_approx(weather.fog_phase,1.)
	# Native wave spawner creates the first real dog, then stage it at the
	# contact boundary for deterministic bite and low-height trace checks.
	for i in 180:
		if not g.wave_actors.is_empty(): break
		g.process_wave(1./60.)
	var skin_ok:=false
	var blast_ok:=false
	var first_id:=0
	var bite_ok:=false
	var hit_ok:=false
	if not g.wave_actors.is_empty():
		var dog:Node3D=g.wave_actors[0]
		var rigs:=dog.find_children("*","Skeleton3D",true,false)
		var weighted:Array=[]
		for m in dog.find_children("*","MeshInstance3D",true,false):
			if m.skin and m.is_visible_in_tree(): weighted.append(m)
		if rigs.size()!=1 or weighted.size()!=1:
			print("FAIL weighted mesh/rig ",weighted.size(),"/",rigs.size());quit(1);return
		var rig:Skeleton3D=rigs[0]
		var mesh:MeshInstance3D=weighted[0]
		var moved:Dictionary={}
		var base:Dictionary={}
		for i in 4:
			var k:=rig.find_bone("Leg%d"%i)
			if k<0: quit(1);return
			base[k]=rig.get_bone_pose_rotation(k)
		var start:=dog.position
		for frame in 30:
			g.process_wave(1./60.)
			for k in base:
				if rig.get_bone_pose_rotation(k).angle_to(base[k])>.025:moved[k]=true
		var blend:=false
		for surf in mesh.mesh.get_surface_count():
			var arr:=mesh.mesh.surface_get_arrays(surf)
			var weights:PackedFloat32Array=arr[Mesh.ARRAY_WEIGHTS]
			for w in weights:
				if w>.01 and w<.99:blend=true;break
		skin_ok=mesh.get_node_or_null(mesh.skeleton)==rig and blend and moved.size()==4 and dog.position.distance_to(start)>.01
		print("weighted bones=",rig.get_bone_count()," moving legs=",moved.size()," blend=",blend)
		g.player.position=Vector3(0,0,16.1)
		dog.position=g.player.position+Vector3(0,0,.82)
		dog.rotation.y=PI
		g.health=100
		g.horde_delay=99.
		dog.set_meta("swing",0.)
		dog.set_meta("attack",-1.)
		g.process_wave(.01)
		g.process_wave(.30)
		var before:bool=g.health==100
		g.process_wave(.05)
		var contact:bool=g.health==92
		g.process_wave(.12)
		bite_ok=before and contact and g.health==92
		var point:Vector3=dog.position
		var low:Dictionary=g.nearest_contact(point+Vector3(-1,.50,0),point+Vector3(1,.50,0))
		var high:Dictionary=g.nearest_contact(point+Vector3(-1,1.45,0),point+Vector3(1,1.45,0))
		hit_ok=low.kind==2 and low.actor==dog and high.kind!=2
		first_id=dog.get_instance_id()
		var kills:int=g.enemies_downed
		g.hit_wave_enemy(dog,dog.position,999)
		g.hit_wave_enemy(dog,dog.position,999)
		blast_ok=g.health==90 and kills+1==g.enemies_downed
		g.horde_delay=.1
		g.health=100
	var seen:Dictionary={}
	seen[first_id]=true
	var dogs_only:=true
	for frame in 10000:
		for actor in g.wave_actors.duplicate():
			var dog:=actor.get_node_or_null("FirehoundVisual") as Node3D
			dogs_only=dogs_only and dog!=null
			seen[actor.get_instance_id()]=true
			g.hit_wave_enemy(actor,actor.global_position+Vector3.UP*.55,100)
		if g.wave_delay>0: break
		g.process_wave(1./60.)
		if frame%45==0: await process_frame
	var clear_ok:bool=g.wave_actors.is_empty() and g.wave_queue.is_empty() and g.wave_delay>0
	if clear_ok: g.process_wave(g.wave_delay+.01)
	var normal:bool=g.wave==6 and not g.wave_actors.is_empty() and g.wave_actors[0].get_node_or_null("FirehoundVisual")==null
	weather.tick(5.)
	var fade:bool=not weather.active and is_zero_approx(weather.fog_phase) and is_equal_approx(weather.environment.fog_density,weather.old_density) and weather.environment.fog_enabled==weather.old_enabled
	print("FIREHOUND ROUND alarm=",alarm," fog=",fog_ok," fade=",fade," bite_once=",bite_ok," low_hit=",hit_ok," budget=",budget," actors=",seen.size()," only=",dogs_only," cleared=",clear_ok," normal=",normal)
	print("skin=",skin_ok," death blast once=",blast_ok)
	quit(0 if skin_ok and blast_ok and alarm and fog_ok and fade and bite_ok and hit_ok and budget and seen.size()==8 and dogs_only and clear_ok and normal and hud==g.night_hud else 1)
