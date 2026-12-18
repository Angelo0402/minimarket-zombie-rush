extends SceneTree
var g
var t:=0.0
var gun_delay:=0.0
var checkpoint:=0
var gate_age:=0.0
var at_next:=0.0
func _initialize() -> void:
	call_deferred("launch")

func launch() -> void:
	g=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	current_scene=g
	g.player.position=Vector3(0,0,18.2)
	process_frame.connect(run_frame)

func point(gm: Node3D, pos: Vector3) -> void:
	var d:Vector3=pos-gm.player.position
	var r:=Vector2(d.x,d.z).length()
	gm.yaw=atan2(-d.x,-d.z)+asin(clampf(0.92/maxf(0.95,r),-0.95,0.95))
	var depth:=sqrt(maxf(r*r-0.92*0.92,0.1))+2.92
	gm.pitch=clampf((1.07+(pos.y-2.48)*10.0/depth)/11.0,-0.27,0.26)
	gm.move_camera()

func run_frame() -> void:
	t+=1.0/30.0
	if t>=8.4:
		print("IMPACT CAPTURE blood hits=",g.blood_hits," stains=",g.blood_marks.size()," rifle pickup=",g.weapon_collected)
		quit(0 if g.blood_hits>=6 and g.weapon_collected else 1)
		return
	gun_delay-=1.0/30.0
	if not is_instance_valid(g):
		if current_scene==null:
			return
		g=current_scene
	if g.district==2:
		at_next+=1.0/30.0
		if at_next>1.45:
			print("V05 CAPTURE PASS: waves and District 2 at ",t)
			quit()
		return
	if t>23.0:
		print("V05 CAPTURE FAILED at wave=",g.wave," enemies=",g.wave_actors.size()," checkpoint=",checkpoint)
		quit(1)
		return
	if g.changing_map:
		return
	# One explicit cut to the earlier, already demonstrated pickup location.
	# The real player-proximity check equips the rifle; no mocked damage or gates.
	if g.wave==1 and checkpoint==0 and g.wave_actors.is_empty() and g.wave_delay<1.65:
		g.player.position=Vector3(0,0,5.70)
		g.yaw=0
		g.pitch=-0.12
		checkpoint=1
		return
	if checkpoint==1:
		if g.wave_delay>0.95:
			return
		g.player.position=Vector3(0,0,17.8)
		checkpoint=2
	if g.wave_cleared:
		gate_age+=1.0/30.0
		if gate_age>1.25:
			var delta:Vector3=Vector3(g.EXIT_X,0,g.EXIT_Z)-g.player.position
			g.yaw=atan2(-delta.x,-delta.z)
			g.pitch=0.0
			g.stick=Vector2(0,-1.0)
		return
	if t>0.83 and not g.wave_actors.is_empty():
		var target:Node3D=g.wave_actors[0]
		for z in g.wave_actors:
			if z.position.distance_squared_to(g.player.position)<target.position.distance_squared_to(g.player.position):
				target=z
		point(g,target.position+Vector3.UP*target.scale.y*0.94)
		# Leave an interval between shots so the projectile and recoil read on video.
		if gun_delay<=0.0:
			g.fire()
			gun_delay=0.33 if g.using_rifle else 0.36
