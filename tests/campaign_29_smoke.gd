extends "res://tests/campaign_28_smoke.gd"

func walk_flank(g:Node,overhead:bool)->bool:
	g.set_camera_mode(overhead)
	g.yaw=0.0
	g.move_camera()
	var start:Vector2=root.get_visible_rect().size*Vector2(0.25,0.55)
	var held:=InputEventScreenTouch.new()
	held.index=29
	held.pressed=true
	held.position=start
	root.push_input(held,true)
	var origin:Vector3=g.player.position
	for direction in [1.,-1.]:
		var drag:=InputEventScreenDrag.new()
		drag.index=29
		drag.position=start+Vector2(91.*direction,0.0)
		root.push_input(drag,true)
		for i in range(20):
			g._process(1.0/60.0)
		if direction==1.0 and g.player.position.x-origin.x<0.8:
			return false
	held.pressed=false
	root.push_input(held,true)
	return g.player.position.distance_to(origin)<0.05 and g.touch_id<0

func verify_tail(arcade:Node)->bool:
	if not super.verify_tail(arcade):
		return false
	arcade.health=57
	arcade.money=173
	arcade.grenades=1
	arcade.equip_special("minigun")
	var metro:Node=await transition(arcade,7,"METRO STATION",true)
	if not is_instance_valid(metro):
		print("V29 FAILURE metro portal")
		return false
	var arrived:Dictionary=get_meta("run_checkpoint",{})
	var metro_load:bool=metro.health==57 and metro.money>=173 and metro.special_weapon=="minigun" and metro.special_ammo["minigun"]==14 and metro.grenades==1 and arrived.district==7 and is_instance_valid(metro.chest)
	var metro_controls:bool=walk_flank(metro,false) and walk_flank(metro,true) and fight_opening(metro)
	if not metro_load or not metro_controls or not exhausted(metro,[7,9,10]):
		print("V29 FAILURE metro load or combat ",[metro_load,metro_controls,metro.wave])
		return false
	metro.health=68
	metro.money=177
	metro.equip_special("minigun")
	var roof:Node=await transition(metro,8,"ROOFTOP RELAY",true)
	if not is_instance_valid(roof):
		print("V29 FAILURE roof portal")
		return false
	var saved:Dictionary=get_meta("run_checkpoint",{}).duplicate()
	var roof_load:bool=roof.health==68 and roof.money>=177 and roof.special_weapon=="minigun" and roof.special_ammo["minigun"]==14 and roof.grenades==1 and saved.district==8 and is_instance_valid(roof.chest)
	roof.money=999
	roof.health=10
	roof.restart_run()
	for i in range(4):
		await process_frame
	roof=await wait_level(8)
	if not is_instance_valid(roof):
		print("V29 FAILURE roof checkpoint availability")
		return false
	var restart:bool=roof.money==saved.money and roof.health==100 and roof.special_weapon=="minigun" and roof.special_ammo["minigun"]==14 and roof.player_dash.active_left<=0 and roof.player_dash.cooldown_left<=0 and roof.chest.rarity==saved.rarity
	var roof_controls:bool=walk_flank(roof,false) and walk_flank(roof,true) and fight_opening(roof)
	var safe_pos:Vector3=roof.player.position
	roof.player.position=roof.exit_position()
	roof.process_wave(0.017)
	var locked_until_clear:bool=not roof.changing_map and is_instance_valid(roof.gate) and roof.gate_message.text.begins_with("GATE LOCKED")
	roof.player.position=safe_pos
	if not roof_load or not restart or not roof_controls or not locked_until_clear or not exhausted(roof,[7,9,11]):
		print("V29 FAILURE roof load, checkpoint, combat ",[roof_load,restart,roof_controls,roof.wave])
		return false

	var roof_unlocked:bool=roof.banner.text=="DISTRICT CLEARED" and roof.has_next_district() and is_instance_valid(roof.gate)
	if not roof_unlocked:
		print("CAMPAIGN FAILURE: rooftop gated ending")
		return false
	roof.health=61
	roof.money=241
	roof.grenades=1
	roof.pistol_ammo=8
	roof.rifle_ammo=13
	roof.chest_rewards["rifle"]="Rare"
	roof.weapon_collected=true
	roof.equip_special("minigun")
	var night:Node=await transition(roof,9,"NIGHT DISTRICT",true)
	if not is_instance_valid(night):
		print("CAMPAIGN FAILURE: physical rooftop to night gate")
		return false
	var night_state:Dictionary=get_meta("run_checkpoint",{}).duplicate(true)
	var carry:bool=night.night_district and is_instance_valid(night.night_combat) and night.health==61 and night.money==241 and night.grenades==1 and night.pistol_ammo==8 and night.rifle_ammo==13 and night.special_weapon=="minigun" and night.special_ammo["minigun"]==14 and night.chest_rewards["rifle"]=="Rare" and night.weapon_collected
	var checkpoint:bool=night_state.get("district")==9 and night_state.get("money")==241 and is_instance_valid(night.chest)
	var normal_entry:bool=not night.intro_playing and not is_instance_valid(night.pause_panel.find_child("NightRetry",true,false)) and not is_instance_valid(night.pause_panel.find_child("NightTitle",true,false))
	night.money=999
	night.health=10
	night.rifle_ammo=1
	night.restart_run()
	for i in range(4):
		await process_frame
	night=await wait_level(9)
	var retry:bool=is_instance_valid(night) and night.health==100 and night.money==241 and night.rifle_ammo==13 and night.special_weapon=="minigun" and night.night_combat.charge==3
	if not (carry and checkpoint and normal_entry and retry):
		print("CAMPAIGN FAILURE: night unlock and carry ",[carry,checkpoint,normal_entry,retry])
		return false
	var finish:bool=exhausted(night,[18,24,30]) and night.enemies_downed==72 and night.banner.text=="RUN COMPLETE" and not night.has_next_district() and not is_instance_valid(night.gate)
	night.player.position=night.exit_position()
	night.process_wave(0.016)
	finish=finish and not night.changing_map
	print("CAMPAIGN districts_7_to_9=true rooftop_locked_until_clear=true rooftop_gate_by_touch=true preserved_loadout=",carry," night_checkpoint=",checkpoint," retry=",retry," night_72_final_only=",finish)
	return finish

# A Night District wave intentionally has a cap of twelve, rather than five.
func exhausted(g:Node,totals:Array[int])->bool:
	if not g.night_district:
		return super.exhausted(g,totals)
	for n in range(1,4):
		var before:int=g.enemies_downed
		for packet in range(42):
			if g.wave_actors.size()>g.night_combat.MAX_ACTIVE:
				return false
			for actor in g.wave_actors.duplicate():
				g.hit_wave_enemy(actor,actor.position+Vector3.UP,99)
			if g.wave_queue.is_empty():
				break
			if g.wave_cleared or g.wave_delay>=0.0:
				return false
			g.update_horde(1.0)
		if g.enemies_downed-before!=totals[n-1]:
			return false
		if n<3:
			if g.wave_delay<=0:
				return false
			g.process_wave(2.4)
			if g.wave!=n+1:
				return false
	return g.wave_cleared
