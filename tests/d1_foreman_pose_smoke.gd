extends SceneTree
const Timeline=preload("res://zombie_attack_timeline.gd")
func _initialize()->void:
	call_deferred("run")

func run()->void:
	var g:Node3D=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.wave=11
	g.spawn_wave_actor("d1_boss",Vector3(0,0,22),0)
	var foreman:Node3D=g.wave_actors.back()
	var before:=foreman.position
	var ok:bool=foreman.get_meta("hp")==28 and is_equal_approx(float(foreman.get_meta("speed")),0.78) and foreman.get_meta("foreman_face")
	ok=ok and foreman.has_node("CharacterSkeleton/Visual_Head/ForemanHelmetAndFace")
	for n in 16:
		g.animate_wave_visual(foreman,"brute",1.0,-1.0,0.0,1.0/60.0)
	ok=ok and is_equal_approx(float(foreman.get_meta("foreman_ground_distance")),0.0) and foreman.position==before
	for n in 65:
		foreman.position.z+=0.78/60.0
		g.animate_wave_visual(foreman,"brute",1.0,-1.0,0.0,1.0/60.0)
	ok=ok and absf(float(foreman.get_meta("foreman_ground_distance"))-(65.0*0.78/60.0))<0.001
	var planted:Vector3=foreman.position
	Timeline.begin(foreman)
	var contact_count:=0
	var asymmetric_windup:=false
	for ms:int in [100,150,150,150,193,1,80,65,250,260]:
		var state:=Timeline.advance(foreman,"brute",float(ms)/1000.0)
		if state.contact:
			contact_count+=1
		var pose:float=state.elapsed
		g.animate_wave_visual(foreman,"brute",0.0,pose,0.0,float(ms)/1000.0)
		if pose>0.40 and pose<0.64:
			asymmetric_windup=asymmetric_windup or absf(foreman.get_node("Body/ArmL").rotation.x-foreman.get_node("Body/ArmR").rotation.x)>0.30
		if ms==193:
			ok=ok and contact_count==0
		if ms==1:
			ok=ok and contact_count==1
	ok=ok and asymmetric_windup and contact_count==1 and foreman.position==planted and foreman.get_meta("hp")==28 and g.health==100
	g.spawn_wave_actor("brute",Vector3(2.5,0,22),1)
	var brute:Node3D=g.wave_actors.back()
	ok=ok and not brute.has_meta("foreman_pose_profile") and brute.find_child("ForemanHelmetAndFace",true,false)==null
	print("D1 FOREMAN ",ok," actual march=",foreman.get_meta("foreman_ground_distance")," contact_count=",contact_count)
	g.queue_free()
	await process_frame
	await process_frame
	quit(0 if ok else 1)
