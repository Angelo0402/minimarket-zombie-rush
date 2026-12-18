extends SceneTree
func _initialize()->void:
	call_deferred("run")

func run()->void:
	var game:Node=load("res://main.tscn").instantiate()
	root.add_child(game)
	current_scene=game
	game.set_process(false)
	var cache:Node3D=game.get_node("WestAmmoCache")
	var aid:Node3D=game.get_node("WestFirstAid")
	var marker:MeshInstance3D=game.cars[0].marker
	var clear_path:bool=cache.position.distance_to(aid.position)>6.0
	clear_path=clear_path and game.constrain_move(Vector3(-19,0,30),cache.position).distance_to(cache.position)<0.05
	game.player.position=cache.position
	cache._process(0.0)
	var full_kept:bool=not cache.used and cache.visible and not game.weapon_collected and game.rifle_ammo==0
	game.pistol_ammo=4
	cache._process(0.0)
	var partial_refilled:bool=cache.used and not cache.visible and game.pistol_ammo==game.PISTOL_CAPACITY
	var no_unlock:bool=not game.weapon_collected and game.rifle_ammo==0 and game.special_ammo.is_empty()
	game.pistol_ammo=2
	cache._process(0.0)
	var once_only:bool=game.pistol_ammo==2 and not cache.is_processing()
	var before:bool=marker.get_meta("status","")=="ready"
	var position0:Vector3=game.cars[0].node.position
	game.trigger_alarm(0)
	var on:bool=game.alarm_car==0 and game.alarm_left==game.ALARM_DURATION and marker.get_meta("status")=="active"
	game.update_alarms(0.33)
	var steady:bool=marker.get_meta("status")=="active"
	game.update_alarms(game.ALARM_DURATION)
	var off:bool=game.alarm_car==-1 and marker.get_meta("status")=="cooldown"
	game.update_alarms(game.ALARM_COOLDOWN+0.2)
	var ready_again:bool=marker.get_meta("status")=="ready" and game.cars[0].node.position==position0
	var district:Node=load("res://levels/boiler_tunnels.tscn").instantiate()
	root.add_child(district)
	district.set_process(false)
	var isolated:bool=not district.has_node("WestAmmoCache") and district.cars.is_empty()
	var new_run:Node=load("res://main.tscn").instantiate()
	root.add_child(new_run)
	new_run.set_process(false)
	var resets_on_new_run:bool=not new_run.get_node("WestAmmoCache").used
	new_run.weapon_collected=true
	new_run.rifle_ammo=1
	new_run.upgrades["flame"]=true
	new_run.special_ammo["flame"]=0
	var new_cache:Node3D=new_run.get_node("WestAmmoCache")
	new_run.player.position=new_cache.position
	new_cache._process(0.0)
	var rifle_cap:int=int(new_run.call("rifle_capacity")) if new_run.has_method("rifle_capacity") else int(new_run.RIFLE_CAPACITY)
	var owned_only:bool=new_run.rifle_ammo==rifle_cap and int(new_run.special_ammo["flame"])==int(new_run.SPECIAL_CAPACITY["flame"]) and not new_run.special_ammo.has("minigun")
	var ok:bool=clear_path and full_kept and partial_refilled and no_unlock and once_only and before and on and steady and off and ready_again and isolated and resets_on_new_run and owned_only
	print("WORLD_INTERACTIONS ok=",ok," clear_path=",clear_path," full_kept=",full_kept," partial_refilled=",partial_refilled," no_unlock=",no_unlock,
		" once_only=",once_only," status=",before and on and steady and off and ready_again," isolated=",isolated," new_run=",resets_on_new_run," owned_only=",owned_only)
	quit(0 if ok else 1)
