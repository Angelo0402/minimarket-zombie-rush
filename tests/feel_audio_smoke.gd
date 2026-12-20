extends SceneTree
## Bloque5 Feel audio: knife whoosh/hit, dry click, reload, Master limiter.
var fails: Array[String] = []
func check(n:String,c:bool)->void:
	print("FEEL_AUDIO ",n,"=",c)
	if not c: fails.append(n)
func limiter_count()->int:
	var n:=0
	for i in range(AudioServer.get_bus_effect_count(0)):
		if AudioServer.get_bus_effect(0,i) is AudioEffectLimiter: n+=1
	return n
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var g:Node=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	current_scene=g
	for i in range(900):
		await process_frame
		if is_instance_valid(g.get("knife_whoosh_sound")): break
	check("sounds_built",is_instance_valid(g.knife_whoosh_sound))
	if not is_instance_valid(g.knife_whoosh_sound):
		print("FEEL_AUDIO RESULT FAIL ",fails); quit(1); return
	for p in [g.knife_whoosh_sound,g.knife_hit_sound,g.dry_click_sound,g.reload_sound]:
		check("stream_"+str(p.stream.resource_path.get_file()),
			p.stream!=null and p.stream.get_length()>0.05 and p.bus==&"World SFX")
	# limiter: exactly one on Master, ceiling -1 dB, idempotent
	check("limiter_one",limiter_count()==1)
	var lim:AudioEffectLimiter=null
	for i in range(AudioServer.get_bus_effect_count(0)):
		if AudioServer.get_bus_effect(0,i) is AudioEffectLimiter:
			lim=AudioServer.get_bus_effect(0,i)
	check("limiter_ceiling",lim!=null and is_equal_approx(lim.ceiling_db,-1.0))
	g.ensure_master_limiter()
	check("limiter_idempotent",limiter_count()==1)
	# knife swing in real scene: whoosh always, hit sound only on contact
	g.intro_playing=false
	g.health=100
	var z:Node3D=null
	for i in range(900):
		await process_frame
		if not g.wave_actors.is_empty():
			z=g.wave_actors[0]; break
	check("zombie_available",is_instance_valid(z))
	if is_instance_valid(z):
		g.player.position=Vector3(0,0,14.5)
		g.yaw=0.0
		z.position=g.player.position+Vector3(0,0,-1.3)
		var w0:int=g.knife_whoosh_count
		var h0:int=g.knife_hit_sound_count
		g.knife_cd=0.0
		g.knife_swing()
		check("knife_whoosh_plays",g.knife_whoosh_count==w0+1)
		check("knife_hit_plays",g.knife_hit_sound_count==h0+1 and g.knife_hits>=1)
	# pistol empty trigger: dry click + reload, mag refilled, no shot spent
	g.special_weapon=""; g.using_rifle=false; g.upgrades.erase("quick_reload")
	g.pistol_ammo=0
	var d0:int=g.dry_click_count
	var r0:int=g.reload_sound_count
	g.emit_round("",false)
	check("dry_click_pistol",g.dry_click_count==d0+1)
	check("reload_pistol",g.reload_sound_count==r0+1 and g.pistol_ammo==g.PISTOL_CAPACITY)
	# quick_reload: reload sound, no dry click, shot still fires
	g.upgrades["quick_reload"]=true
	g.pistol_ammo=0
	d0=g.dry_click_count; r0=g.reload_sound_count
	g.emit_round("",false)
	check("quick_reload_no_dry",g.dry_click_count==d0 and g.reload_sound_count==r0+1)
	check("quick_reload_fires",g.pistol_ammo==g.PISTOL_CAPACITY-1)
	g.upgrades.erase("quick_reload")
	# special weapon empty trigger: dry click, falls back to pistol
	g.special_weapon="smg"; g.special_ammo["smg"]=0
	d0=g.dry_click_count
	g.emit_round("smg",false)
	check("dry_click_special",g.dry_click_count==d0+1 and g.special_weapon=="")
	# ammo refill (Max Ammo path): reload sound
	g.pistol_ammo=3
	r0=g.reload_sound_count
	check("refill_reload_sound",g.refill_owned_ammo() and g.reload_sound_count==r0+1)
	print("FEEL_AUDIO RESULT ","PASS" if fails.is_empty() else "FAIL "+str(fails))
	quit(0 if fails.is_empty() else 1)
