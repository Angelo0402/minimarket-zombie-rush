extends SceneTree

func _initialize()->void:
	call_deferred("run")

func run()->void:
	var g:Node=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	g.set_process(false)
	await process_frame
	var h=g.mobile_combat_hud
	var cases:Dictionary={}
	g.health=26
	g.refresh()
	cases["health_normal"]=not h.low_health
	g.health=25
	g.refresh()
	cases["health_low"]=h.low_health and h.show_polish()
	paused=true
	cases["pause_suppression"]=not h.show_polish()
	paused=false
	g.intro_playing=true
	g.refresh()
	cases["intro_suppression"]=not h.show_polish()
	g.intro_playing=false
	g.changing_map=true
	g.refresh()
	cases["load_suppression"]=not h.show_polish()
	g.changing_map=false
	g.health=100
	g.pistol_ammo=3
	g.sync_weapon()
	g.refresh()
	cases["pistol_low"]=h.ammo_warning()=="LOW AMMO"
	g.pistol_ammo=0
	g.sync_weapon()
	g.refresh()
	cases["pistol_reload"]=h.ammo_warning()=="RELOAD"
	g.fire()
	cases["pistol_reloads"]=g.pistol_ammo==g.PISTOL_CAPACITY and h.ammo_warning()==""
	for key in ["minigun","flame"]:
		g.upgrades[key]=true
		g.special_ammo[key]=5 if key=="minigun" else 3
		g.equip_special(key)
		cases[key+"_low"]=h.capacity==int(g.SPECIAL_CAPACITY[key]) and h.ammo_warning()=="LOW AMMO"
	g.upgrades["rapid"]=true
	g.equip(false)
	g.pistol_ammo=4
	g.sync_weapon()
	g.refresh()
	cases["rapid_normal"]=h.ammo_warning()==""
	g.pistol_ammo=3
	g.sync_weapon()
	g.refresh()
	cases["rapid_low"]=h.ammo_warning()=="LOW AMMO"
	var still_pending:bool=not g.wave_queue.is_empty()
	for a in g.wave_actors:
		a.queue_free()
	g.wave_actors.clear()
	g.wave_delay=2.35
	g.refresh()
	cases["queued_no_countdown"]=still_pending and h.next_wave_seconds==0
	g.wave_queue.clear()
	g.refresh()
	cases["countdown_ceil"]=h.next_wave_seconds==3
	g.wave_delay=0.1
	g.refresh()
	cases["countdown_no_zero"]=h.next_wave_seconds==1
	g.process_wave(.15)
	cases["next_wave_resets"]=g.wave==2 and h.next_wave_seconds==0 and not g.wave_actors.is_empty()
	g.player.position=g.rifle_drop.position
	g._process(.02)
	cases["rifle_first_pickup"]=h.rifle_pickup_notice and h.weapon=="RIFLE" and h.rounds==g.RIFLE_CAPACITY
	var until:float=g.rifle_pickup_notice_until
	g._process(.10)
	cases["rifle_once"]=is_equal_approx(g.rifle_pickup_notice_until,until)
	g.tick=until+.01
	g.refresh()
	cases["rifle_expires"]=not h.rifle_pickup_notice
	g.fire_cd=0
	g.rifle_ammo=2
	g.sync_weapon()
	g.refresh()
	cases["rifle_low"]=h.ammo_warning()=="LOW AMMO"
	g.rifle_ammo=1
	g.pistol_ammo=6
	g.sync_weapon()
	g.fire()
	cases["rifle_auto_fallback"]=h.weapon=="PISTOL" and h.rounds==6 and h.ammo_warning()==""
	var ok:=not cases.values().has(false)
	print("HUD POLISH ",cases)
	quit(0 if ok else 1)
