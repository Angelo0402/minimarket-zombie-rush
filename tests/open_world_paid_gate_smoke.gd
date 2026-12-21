extends SceneTree
## Native gameplay contract: Title to Open World, real sticks/rounds, and one gate payment.
const STREET:=Vector3(-7.30,0,90.25)
const INSIDE:=Vector3(-13.5,0,90.25)
var g

func _initialize()->void:
	call_deferred("run")

func enter()->bool:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	for i in 1000:
		if not g.intro_playing: break
		await process_frame
	return not g.intro_playing and is_instance_valid(g.get("service_gate"))

func clear_round()->bool:
	for frame in 12000:
		for actor in g.wave_actors.duplicate():
			g.hit_wave_enemy(actor,actor.global_position+Vector3.UP,99999)
		if g.wave_cleared or g.wave_delay>0: return not g.wave_cleared
		g.process_wave(1.0/30.0)
		if frame%45==0: await process_frame
	return false

func steer(target:Vector3)->void:
	var d:Vector3=target-g.player.position
	var local:=Basis(Vector3.UP,-g.yaw)*d.normalized()
	g.stick=Vector2(local.x,local.z)

func walk(target:Vector3)->bool:
	for i in 280:
		if g.player.position.distance_to(target)<.16:
			g.stick=Vector2.ZERO
			return true
		steer(target)
		await process_frame
	g.stick=Vector2.ZERO
	return false

func ray_blocked()->bool:
	return int(g.nearest_contact(STREET+Vector3.UP,INSIDE+Vector3.UP,true).kind)!=0

func tap(action:Button,index:int)->void:
	var e:=InputEventScreenTouch.new()
	e.position=action.get_global_rect().get_center()
	e.index=index
	e.pressed=true
	g._input(e)
	e.pressed=false
	g._input(e)

func run()->void:
	if not (await enter()):
		print("FAIL paid gate missing on Title -> Play")
		quit(1)
		return
	var gate=g.service_gate
	var player=g.player
	var hud=g.night_hud
	var cleared:=true
	for i in range(1,4):
		if g.wave!=i or not (await clear_round()):
			cleared=false
			break
		g.process_wave(float(g.wave_delay)+.01)
	var round_only:bool=cleared and g.wave==4 and not gate.purchased and ray_blocked()
	var far_reject:bool=not gate.purchase()
	g.player.position=INSIDE
	var wrong_side:bool=not gate.purchase()
	g.player.position=STREET
	for i in 50:
		steer(INSIDE)
		await process_frame
	g.stick=Vector2.ZERO
	var blocked:bool=g.player.position.x>-8.22 and ray_blocked() and gate.panel.visible
	var sweep:Vector3=g.constrain_move(STREET,INSIDE)
	blocked=blocked and sweep.x>-8.22
	g.money=39
	tap(gate.action,81)
	var broke:bool=g.money==39 and not gate.purchased and ray_blocked()
	g.money=40
	g.fire_cd=0.0
	var ammo:int=g.pistol_ammo
	var origin_scene:=current_scene
	tap(gate.action,82)
	var instant:bool=gate.purchased and not gate.open_clear and g.money==0 and ray_blocked()
	var duplicate:bool=not gate.purchase()
	for i in 23: await process_frame
	var open:bool=gate.open_clear and not ray_blocked() and not gate.panel.visible and g.pistol_ammo==ammo and g.shoot_touch<0
	var inward:=await walk(INSIDE)
	var back_limit:Vector3=g.constrain_move(INSIDE,Vector3(-18,0,90.25))
	var bounded:=back_limit.x>-15.03 and back_limit.x<-14.64
	var outward:=await walk(STREET)
	var retained:bool=origin_scene==current_scene and g.player==player and g.night_hud==hud and g.wave==4 and g.money==0
	var fresh:=await enter()
	fresh=fresh and not g.service_gate.purchased and not g.service_gate.open_clear and ray_blocked()
	print("NORTH DOOR round=",round_only," out_of_range=",far_reject and wrong_side," blocked=",blocked," funds=",broke," one_charge=",instant and duplicate," opened=",open," two_way=",inward and outward and bounded," retained=",retained," fresh=",fresh)
	quit(0 if round_only and far_reject and wrong_side and blocked and broke and instant and duplicate and open and inward and outward and bounded and retained and fresh else 1)
