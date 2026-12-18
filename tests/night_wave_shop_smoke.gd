extends SceneTree
const DT:=1.0/60.0
var g:Node3D
var checks:Dictionary={}

func _initialize()->void: call_deferred("run")

func tap(button:Button,index:=4)->void:
	var point:=button.get_global_rect().get_center()
	for down:bool in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.position=point
		e.index=index
		e.pressed=down
		root.push_input(e,true)

func night()->void:
	change_scene_to_file("res://levels/night_district.tscn")
	await scene_changed
	await process_frame
	g=current_scene
	g.set_process(false)

func clear_wave()->bool:
	var wave:int=g.wave
	for i in range(600):
		for actor:Node3D in g.wave_actors.duplicate():
			g.hit_wave_enemy(actor,actor.position+Vector3.UP*0.9,40)
		if g.wave_delay>0.0 or g.wave_cleared:
			return g.wave==wave and g.wave_actors.is_empty() and g.wave_queue.is_empty()
		g.process_wave(DT)
	return false

func run()->void:
	await night()
	var kiosk:CanvasLayer=g.upgrade_kiosk
	checks["not_available_during_combat"]=not kiosk.action.visible and not kiosk.opened and not kiosk.continue_button.visible
	checks["genuine_first_clear"]=clear_wave() and kiosk.action.visible and kiosk.continue_button.visible and is_equal_approx(g.wave_delay,2.35)
	g.process_wave(2.34)
	checks["ignored_original_timer"]=g.wave==1 and g.wave_delay>0.0
	g.process_wave(0.02)
	checks["ignore_advances_without_modal"]=g.wave==2 and not kiosk.action.visible and not kiosk.opened and kiosk.offered_wave==-1
	checks["genuine_second_clear"]=clear_wave() and kiosk.action.visible
	g.money=30
	await process_frame
	tap(kiosk.action)
	await process_frame
	checks["touch_opens_with_bounded_live_timer"]=kiosk.opened and kiosk.menu.visible and not paused and is_equal_approx(g.wave_delay,kiosk.NIGHT_SHOP_SECONDS)
	var cam_before:bool=g.top_down
	var escape:=InputEventKey.new()
	escape.pressed=true
	escape.physical_keycode=KEY_ESCAPE
	root.push_input(escape,true)
	tap(g.pause_panel.camera_button,12)
	tap(g.pause_panel.start_button,13)
	checks["shop_cannot_pause_or_switch_camera"]=not paused and g.top_down==cam_before and kiosk.opened
	var before:Vector3=g.player.position
	var ammo:int=g.pistol_ammo
	g.stick=Vector2(0,-1)
	g.shoot_touch=8
	g._process(0.5)
	checks["live_modal_does_not_leak_aim_or_fire"]=g.player.position.is_equal_approx(before) and g.pistol_ammo==ammo and is_equal_approx(g.wave_delay,11.5)
	kiosk.open_shop()
	checks["already_open_cannot_reset_timer"]=is_equal_approx(g.wave_delay,11.5)
	tap(kiosk.cards["minigun"],5)
	var paid:int=g.money
	tap(kiosk.cards["minigun"],6)
	checks["one_purchase_no_duplicate_charge"]=g.upgrades.has("minigun") and paid==0 and g.money==paid and g.special_ammo.minigun>0
	await process_frame
	tap(kiosk.back_button)
	g.process_wave(DT)
	checks["native_continue_closes_and_starts_wave"]=g.wave==3 and not kiosk.opened and not kiosk.menu.visible and not kiosk.action.visible and not is_instance_valid(root.gui_get_focus_owner())
	checks["no_purchase_after_close"]=not kiosk.choose("flame")
	checks["final_clear_offers_nothing"]=clear_wave() and g.wave_cleared and not kiosk.action.visible and not kiosk.continue_button.visible
	await night()
	kiosk=g.upgrade_kiosk
	checks["genuine_clear_for_timeout"]=clear_wave()
	tap(kiosk.action)
	await process_frame
	var pending:=InputEventScreenTouch.new()
	pending.position=kiosk.cards["minigun"].get_global_rect().get_center()
	pending.index=21
	pending.pressed=true
	root.push_input(pending,true)
	g._process(12.05)
	pending.pressed=false
	root.push_input(pending,true)
	checks["timeout_clears_inflight_touch"]=kiosk.touch_owner==-1 and not g.upgrades.has("minigun")
	checks["automatic_timeout_even_when_open"]=g.wave==2 and not kiosk.opened and not kiosk.menu.visible and not paused
	print("NIGHT_WAVE_SHOP ",JSON.stringify(checks))
	quit(1 if checks.values().has(false) else 0)
