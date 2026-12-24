extends SceneTree

func _initialize()->void:
	call_deferred("run")

func frames(count:int)->void:
	for i in range(count):
		await process_frame

func run()->void:
	change_scene_to_file("res://levels/night_district.tscn")
	await frames(6)
	var night:Node=current_scene
	var campaign_clean:bool=is_instance_valid(night) and night.get("open_world")!=true and not is_instance_valid(night.find_child("OpenWorldSwarm",true,false))
	change_scene_to_file("res://levels/open_world.tscn")
	await frames(12)
	var g:Node=current_scene
	var swarm:Node=g.find_child("OpenWorldSwarm",true,false) if is_instance_valid(g) else null
	var loaded:bool=is_instance_valid(g) and g.get("open_world")==true and is_instance_valid(swarm)
	if loaded:
		for i in range(20):
			swarm._process(0.05)
	var counts:Dictionary=swarm.counts() if loaded else {}
	var rigs:int=int(counts.get("rigs",0))
	var impostors:int=int(counts.get("impostors",0))
	var density_ok:bool=loaded and float(counts.get("density",0.0))>=0.5
	var packs_ok:bool=loaded and swarm.packs.size()>=4
	var lod_ok:bool=loaded and rigs>=6 and (int(counts.get("close",0))+int(counts.get("mid",0)))>=4
	var crowd_ok:bool=loaded and impostors>=8
	var shootable:bool=loaded and swarm.shootable().size()>=1
	if shootable:
		var victim:Node3D=swarm.shootable()[0]
		var hp_before:=int(victim.get_meta("hp"))
		g.hit_wave_enemy(victim,victim.position+Vector3.UP,1)
		shootable=int(victim.get_meta("hp"))==hp_before-1
	var campaign_wave:bool=loaded and g.wave_actors.size()<=16
	var ok:bool=campaign_clean and loaded and density_ok and packs_ok and lod_ok and crowd_ok and shootable and campaign_wave
	print("OPEN WORLD SWARM ",ok," campaign_clean=",campaign_clean," rigs=",rigs," close=",counts.get("close",-1)," mid=",counts.get("mid",-1)," impostors=",impostors," packs=",swarm.packs.size() if loaded else -1," shoot=",shootable," wave=",g.wave_actors.size() if loaded else -1)
	quit(0 if ok else 1)
