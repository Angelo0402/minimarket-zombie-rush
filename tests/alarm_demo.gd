extends SceneTree
var g
var t:=0.0
var fired:=false
var attracted:=false
var peak:=0
var escaped:=false
var retreat_origin:=Vector3.ZERO
var car:Node3D
var initial:Node3D
func _initialize() -> void:
	call_deferred("launch")
func launch() -> void:
	g=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	current_scene=g
	g.player.position=Vector3(8.60,0,18.85)
	retreat_origin=g.player.position
	car=g.cars[2].node
	initial=g.wave_actors[0]
	initial.position=Vector3(7.40,0,16.85)
	g.wave_actors[1].position=Vector3(8.18,0,15.42)
	g.announce("CAR ALARM  •  SOUND DECOY",1.3)
	process_frame.connect(run_frame)
func face(target: Vector3) -> void:
	var d:Vector3=target-g.player.position
	var r:=Vector2(d.x,d.z).length()
	g.yaw=atan2(-d.x,-d.z)+asin(clampf(0.92/maxf(0.99,r),-0.93,0.93))
	var depth:=sqrt(maxf(r*r-0.92*0.92,0.1))+2.92
	g.pitch=clampf((1.07+(target.y-2.48)*10.0/depth)/11.0,-0.27,0.26)
	g.move_camera()
func run_frame() -> void:
	t+=1.0/30.0
	var focus:=car.position+Vector3.UP*0.73
	if not fired and t<0.72:
		focus=Vector3(9.2,0.98,15.0)
	face(focus)
	if t>=1.23 and not fired:
		g.camera.look_at(car.position+Vector3.UP*0.65)
		g.fire()
		fired=true
	if g.alarm_car>=0:
		attracted=true
	peak=maxi(peak,g.distracted_count)
	if t>2.15 and t<3.0:
		var dir:=Basis(Vector3.UP,-g.yaw)*Vector3(-0.62,0,0.32)
		g.stick=Vector2(dir.x,dir.z)
	else:
		g.stick=Vector2.ZERO
	if g.player.position.distance_to(retreat_origin)>1.50:
		escaped=true
	if t>=10.1:
		var resumed:bool=g.alarm_car<0 and not initial.get_meta("investigating")
		print("ALARM CAPTURE activated=",attracted," attracted max=",peak," repositioned=",escaped," resumed=",resumed)
		quit(0 if attracted and peak>=2 and escaped and resumed else 1)
