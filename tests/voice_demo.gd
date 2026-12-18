extends SceneTree
var g
var t:=0.0
var stage:=-1
var actor:Node3D
var fired:=false
var first_shots:=0
func _initialize() -> void:
	call_deferred("launch")
func launch() -> void:
	g=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	current_scene=g
	process_frame.connect(run_frame)

func stage_cast(kind: String,n: int,title: String,spawn_z: float) -> void:
	for z in g.wave_actors:
		z.queue_free()
	g.wave_actors.clear()
	g.wave=n
	g.start_wave()
	actor=null
	for z in g.wave_actors.duplicate():
		if actor==null and z.get_meta("kind")==kind:
			actor=z
		else:
			g.wave_actors.erase(z)
			z.queue_free()
	g.player.position=Vector3(0.25,0,17.3)
	actor.position=Vector3(0.50,0,spawn_z)
	g.yaw=0
	g.stick=Vector2.ZERO
	g.pitch=-0.14
	g.announce(title,2.0)
	fired=false

func run_frame() -> void:
	t+=1.0/30.0
	if stage<0:
		stage=0
		stage_cast("walker",1,"NORMAL  •  GRUÑIDO, IMPACTO Y CAÍDA",14.55)
	if stage==0 and t>0.85+first_shots*0.50 and first_shots<3 and is_instance_valid(actor):
		var loc:Vector3=actor.position+Vector3.UP*0.93
		g.camera.look_at(loc)
		g.fire()
		first_shots+=1
	if stage==0 and t>3.35:
		stage=1
		stage_cast("runner",2,"CORREDOR  •  GRITO Y EMBESTIDA",12.75)
	if stage==1 and t>6.0:
		stage=2
		stage_cast("brute",3,"GRANDOTE  •  RUGIDO Y GOLPE",15.85)
	if stage==2 and t>=8.1 and not fired:
		fired=true
		if is_instance_valid(actor):
			var pos:Vector3=actor.position+Vector3.UP*1.34
			var d:Vector3=pos-g.player.position
			var r:=Vector2(d.x,d.z).length()
			g.yaw=atan2(-d.x,-d.z)+asin(clampf(0.92/maxf(0.98,r),-0.90,0.90))
			g.move_camera()
			g.camera.look_at(pos)
			g.fire()
	if t>=9.1:
		print("VOICE CAPTURE ",g.voices.event_counts," / blood hits=",g.blood_hits)
		quit()
