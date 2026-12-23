extends SceneTree
const Models=preload("res://levels/arsenal_models.gd")
var errors:Array[String]=[]
func _initialize():run.call_deferred()
func ck(b:bool,s:String):
	if not b:errors.append(s)
func tap(b:Button):
	var p:=b.get_global_rect().get_center()
	for down:bool in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.index=0
		e.position=p
		e.pressed=down
		root.push_input(e,true)
		await process_frame
func run():
	change_scene_to_file("res://menu/title.tscn");await scene_changed
	current_scene.play.pressed.emit();await scene_changed
	var g=current_scene
	for i in 900:
		if not g.intro_playing:break
		await process_frame
	var hud=g.night_hud
	var actor=g.player
	var w:int=g.wave
	var k=g.upgrade_kiosk
	g.player.position=Vector3(-10,0,11.8)
	g.money=150
	await process_frame
	await tap(k.action)
	if not k.opened or not paused:
		print("PREVIEW FAIL kiosk did not open from actual touch")
		quit(1);return
	ck(not k.cards.has("coin_magnet") and k.selected_offer=="smg" and k.menu.find_children("*","GridContainer",true,false).is_empty(),"initial inspector/card grid")
	for key:String in ["smg","sniper","heavy_rifle","burst_rifle"]:
		await tap(k.cards[key])
		var model:Node=k.preview.mount.get_child(0) if k.preview.mount.get_child_count()==1 else null
		ck(k.selected_offer==key and is_instance_valid(model) and model.scene_file_path==Models.PACK_SCENES[key].resource_path and k.preview.viewport.world_3d!=g.get_world_3d() and not model.find_children("*","MeshInstance3D",true,false).is_empty(),"exact preview "+key)
		ck(g.money==150 and not g.upgrades.has(key),"charge on selection "+key)
	var key:String="burst_rifle"
	var price:int=g.Arsenal.CATALOG[key].price
	await tap(k.buy_button)
	var charged:int=g.money
	var ammo:int=g.special_ammo.get(key,-1)
	await tap(k.buy_button)
	ck(g.upgrades.has(key) and g.special_weapon==key and charged==150-price and g.money==charged and ammo>0 and g.special_ammo[key]==ammo,"purchase single debit")
	await tap(k.upgrades_tab)
	await tap(k.cards["minigun"])
	ck(g.money==charged and k.preview.mount.get_child_count()==0 and k.preview_hint.text=="3D preview pending","no fake model / no debit")
	await tap(k.back_button)
	ck(not paused and not k.opened and k.preview.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED and k.preview.mount.get_child_count()==0 and current_scene==g and g.player==actor and g.night_hud==hud and w==g.wave,"close/resume")
	print("UPGRADE_PREVIEW ", "PASS" if errors.is_empty() else str(errors)," balance=",charged," price=",price)
	quit(0 if errors.is_empty() else 1)
