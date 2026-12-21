extends SceneTree
## Asset contract, deliberately not a live round.
const Art:=preload("res://dog_round_visual.gd")

func _initialize()->void:
	call_deferred("run")

func limb_angles(model:Node3D)->Array[Vector3]:
	var result:Array[Vector3]=[]
	for i in 4:
		var upper:=model.get_node_or_null("Chest/Leg%d"%i) as Node3D
		if upper==null: return []
		var lower:=upper.get_node_or_null("Lower") as Node3D
		if lower==null: return []
		var paw:=lower.get_node_or_null("Paw") as Node3D
		if paw==null: return []
		result.append(Vector3(upper.rotation.x,lower.rotation.x,paw.rotation.x))
	return result

func run()->void:
	var world:=Node3D.new()
	root.add_child(world)
	var actor:=Node3D.new()
	world.add_child(actor)
	var model:=Art.build()
	actor.add_child(model)
	Art.animate(actor,1,-1,0,1.0/60.0)
	var idle:=limb_angles(model)
	var initial_phase:float=model.get_meta("gait")
	for i in 10:
		actor.position.z+=.037
		Art.animate(actor,1,-1,0,1.0/60.0)
	var running:=limb_angles(model)
	var phase:float=model.get_meta("gait")
	var gait_ok:=idle.size()==4 and running.size()==4 and not is_equal_approx(phase,initial_phase)
	if gait_ok:
		for i in 4:
			gait_ok=gait_ok and running[i].is_finite() and running[i].distance_to(idle[i])>.01
	for i in 15: Art.animate(actor,1,-1,0,1.0/60.0)
	var no_slide:=is_equal_approx(phase,float(model.get_meta("gait")))
	var jaw:=model.get_node("Chest/Head/Jaw") as Node3D
	var relaxed:=jaw.rotation.x
	Art.animate(actor,0,.40,0,1.0/60.0)
	var bite:=absf(jaw.rotation.x-relaxed)>.30
	var fire:=model.get_node("Chest/Embers") as Node3D
	var has_embers:=fire.get_child_count()==5 and fire.visible
	Art.defeat(world,actor)
	Art.defeat(world,actor)
	var burst_count:=world.find_children("FirehoundAshPop","Node3D",false,false).size()
	for i in 32: await process_frame
	var collapse:=model.rotation.z>1.35 and model.position.y<-.16 and not fire.visible
	var burst:=burst_count==1 and world.find_children("FirehoundAshPop","Node3D",false,false).is_empty()
	print("FIREHOUND ART gait=",gait_ok," no_slide=",no_slide," bite_pose=",bite," embers=",has_embers," collapse=",collapse," single_ash=",burst)
	quit(0 if gait_ok and no_slide and bite and has_embers and collapse and burst else 1)
