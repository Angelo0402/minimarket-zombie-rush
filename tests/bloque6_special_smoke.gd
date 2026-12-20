extends SceneTree
## Bloque6 gameplay smoke: dogs 5 fog+alarm, boss 11, guaranteed drop.
const D:=preload("res://coop/round_director.gd")
var fails:Array[String]=[]
func check(n:String,c:bool)->void:
	print("B6 ",n,"=",c)
	if not c: fails.append(n)
func _initialize()->void:
	call_deferred("run")
func run()->void:
	check("director_phases",D.phase_for(5)=="dogs" and D.phase_for(10)=="dogs" and D.phase_for(15)=="dogs" and D.phase_for(11)=="boss" and D.phase_for(6)=="active")
	check("director_fog_cue",D.fog_target_for("dogs")==1.0 and D.fog_target_for("boss")==0.38 and D.cue_for(5)=="HOUNDS IN THE FOG")
	check("director_stats",int(D.stats_for("dog").hp)==3 and float(D.stats_for("dog").speed)>3.0 and int(D.stats_for("boss").hp)==16 and int(D.stats_for("boss").damage)==27)
	var g=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	g.set_process(false)
	await process_frame
	g.player.position=Vector3(0,0,10.8)
	g.yaw=PI; g.pitch=-0.08; g.move_camera()
	check("invalid_round_noop",g.start_special_round(6).is_empty() and g.special_round==0)
	var info:Dictionary=g.start_special_round(5)
	check("dogs5_spawn_queue",info.phase=="dogs" and info.spawned==4 and info.queued==4 and g.wave==5)
	var dogs_ok:bool=g.wave_actors.size()==4
	for a in g.wave_actors:
		dogs_ok=dogs_ok and a.get_meta("kind")=="dog" and int(a.get_meta("hp"))==3 and bool(a.get_meta("is_glb",false)) and a.find_child("Skeleton3D",true,false)!=null and not g.hears_alarm(a)
	check("dogs_actors_hunt_not_decoyed",dogs_ok)
	check("dogs_alarm_cue",g.alarm_car>=0 and g.alarm_left>6.0 and g.cars[g.alarm_car].horn.playing)
	g.update_special_round(1.5)
	check("fog_half_in",g.fog_level>0.45 and g.fog_level<0.55)
	g.update_special_round(1.5)
	check("fog_full_density",g.fog_level>=0.99 and g.world_env.environment.fog_density>0.05)
	# Dog hitbox is low: ray at body height hits, ray over the back misses.
	var dog:Node3D=g.wave_actors[0]
	dog.position=Vector3(0,0,14.0)
	var low:Dictionary=g.nearest_contact(Vector3(0,0.5,11.0),Vector3(0,0.5,17.0))
	var high:Dictionary=g.nearest_contact(Vector3(0,1.45,11.0),Vector3(0,1.45,17.0))
	check("dog_low_hitbox",low.kind==2 and low.actor==dog and not (high.kind==2 and high.actor==dog))
	# Gallop: hellhound GLB Run clip, speed follows stride (bloque8).
	var dap:AnimationPlayer=dog.find_child("AnimationPlayer",true,false)
	for i in range(20):
		preload("res://zombie_motion.gd").animate(dog,"dog",1.0,-1.0,0.0,1.0/60.0)
	check("dog_gallop",dap!=null and dap.current_animation=="Run" and float(dog.get_meta("glb_anim_speed",0.0))>0.5)
	# Clear dogs: guaranteed drop, fog out, no district clear.
	g.wave_queue.clear()
	var drops_before:int=g.drops.size()+g.ammo_drops.size()
	var actors:Array=g.wave_actors.duplicate()
	for a in actors:
		g.hit_wave_enemy(a,a.position+Vector3.UP*0.5,99,Vector3(0,0,1))
	check("dogs_cleared_guaranteed_drop",g.special_round==0 and g.special_phase=="" and not g.wave_cleared and g.drops.size()+g.ammo_drops.size()>drops_before and g.banner.text=="HOUNDS CLEARED")
	g.update_special_round(5.0)
	check("fog_out_5s",g.fog_level<=0.01 and absf(g.world_env.environment.fog_density-g.base_fog_density)<0.002)
	# Boss 11.
	var binfo:Dictionary=g.start_special_round(11)
	check("boss11_spawn_queue",binfo.phase=="boss" and binfo.spawned==3 and binfo.queued==10 and g.wave==11)
	var boss:Node3D=g.wave_actors[0]
	check("boss_actor",boss.get_meta("kind")=="boss" and int(boss.get_meta("hp"))==16 and boss.scale.y>1.9 and boss.has_node("BossGlow") and not g.hears_alarm(boss))
	check("boss_hp_bar_alarm",is_instance_valid(g.roof_boss) and g.roof_boss.visible and g.roof_boss.hp==16 and g.alarm_car>=0)
	g.hit_wave_enemy(boss,boss.position+Vector3.UP*1.4,1,Vector3(0,0,1))
	check("boss_hp_bar_updates",int(boss.get_meta("hp"))==15 and g.roof_boss.hp==15)
	g.update_special_round(3.0)
	check("boss_fog_tint",g.fog_level>0.35 and g.fog_level<0.41)
	print("BLOQUE6 SPECIAL RESULT ","PASS" if fails.is_empty() else "FAIL "+str(fails))
	quit(0 if fails.is_empty() else 1)
