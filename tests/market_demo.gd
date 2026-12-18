extends SceneTree
var g
var t:=0.0
var phase:=0
var ammo_claimed:=false

func _initialize() -> void:
	call_deferred("launch")

func launch() -> void:
	g=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	current_scene=g
	g.player.position=Vector3(-10.48,0,12.60)
	g.yaw=0.04
	g.pitch=-0.085
	g.money=95
	g.enemies_downed=2
	g.move_camera()
	g.refresh()
	process_frame.connect(run_frame)

func face(actor: Node3D) -> void:
	var d:Vector3=actor.position-g.player.position
	var r:=Vector2(d.x,d.z).length()
	g.yaw=atan2(-d.x,-d.z)+asin(clampf(0.92/maxf(0.94,r),-0.97,0.97))
	var depth:=sqrt(maxf(r*r-0.92*0.92,0.1))+2.92
	g.pitch=clampf((1.07+(actor.scale.y*0.94-2.48)*10.0/depth)/11.0,-0.27,0.26)
	g.move_camera()

func run_frame() -> void:
	t+=1.0/30.0
	var kiosk:CanvasLayer=g.upgrade_kiosk
	if t>=1.65 and phase==0:
		phase=1
		kiosk.action.pressed.emit()
	if t>=2.88 and phase==1:
		phase=2
		kiosk.cards["minigun"].pressed.emit()
	if t>=3.63 and phase==2:
		phase=3
		kiosk.cards["flame"].pressed.emit()
	if t>=4.36 and phase==3:
		phase=4
		kiosk.cards["rapid"].pressed.emit()
	if t>=5.36 and phase==4:
		phase=5
		kiosk.close_shop()
		g.player.position=Vector3(0,0,17.2)
		g.yaw=0
		g.pitch=-0.10
		g.wave_actors[0].position=Vector3(0.88,0,13.9)
		g.wave_actors[1].position=Vector3(-2.37,0,12.2)
		g.move_camera()
	if phase==5 and t<6.56 and not g.wave_actors.is_empty():
		face(g.wave_actors[0])
		g.shoot_mouse=true
	if t>=6.56 and phase==5:
		phase=6
		g.shoot_mouse=false
		g.equip_special("minigun")
		g.fire_cd=0.0
	if phase==6 and t<7.68 and not g.wave_actors.is_empty():
		face(g.wave_actors[0])
		g.shoot_mouse=true
	if t>=7.68 and phase==6:
		phase=7
		g.shoot_mouse=false
	if t>=8.9 and not ammo_claimed and not g.ammo_drops.is_empty():
		var crate:Node3D=g.ammo_drops[0]
		var toward:Vector3=crate.position-g.player.position
		toward.y=0
		var local:Vector3=Basis(Vector3.UP,-g.yaw)*toward.normalized()
		g.stick=Vector2(local.x,local.z)*0.93
	elif t>=8.95 and not ammo_claimed:
		ammo_claimed=true
		g.stick=Vector2.ZERO
	if t>=11.0:
		var ok:bool=g.upgrades.size()==3 and g.blood_hits>=4 and ammo_claimed and g.special_ammo.minigun==24
		print("MARKET CAPTURE ",ok," owned=",g.upgrades," hits=",g.blood_hits," drop=",ammo_claimed," ammo=",g.special_ammo)
		quit(0 if ok else 1)
