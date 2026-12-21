extends SceneTree
## Walk/run cycle: legs swing opposite, knees bend in swing only,
## body bobs, stopping blends to rest without snap.
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var g=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	g.set_process(false)
	await process_frame
	var hero:Node3D=g.player
	var max_knee:=0.0
	var min_knee:=0.0
	var max_bob:=0.0
	var opposite:=false
	for i in range(120):
		g.walk(hero,1.0,1.0/60.0,i>60)
		var shin:Node3D=hero.get_node("LegL/ShinL")
		max_knee=maxf(max_knee,shin.rotation.x)
		min_knee=minf(min_knee,shin.rotation.x)
		max_bob=maxf(max_bob,hero.get_node("Body").position.y)
		if hero.get_node("LegL").rotation.x*hero.get_node("LegR").rotation.x<-0.05:
			opposite=true
	var leg_before:float=hero.get_node("LegL").rotation.x
	g.walk(hero,0.0,1.0/60.0)
	var no_snap:=absf(hero.get_node("LegL").rotation.x-leg_before)<0.2
	for i in range(90):
		g.walk(hero,0.0,1.0/60.0)
	var rested:=absf(hero.get_node("LegL").rotation.x)<0.05 and absf(hero.get_node("LegL/ShinL").rotation.x)<0.05
	# Idle pose -> anim: head look-around and toe-tap keep moving at rest.
	var head_min:=999.0
	var head_max:=-999.0
	var foot_max:=0.0
	for i in range(240):
		g.walk(hero,0.0,1.0/60.0)
		head_min=minf(head_min,hero.get_node("Body/Head").rotation.y)
		head_max=maxf(head_max,hero.get_node("Body/Head").rotation.y)
		foot_max=maxf(foot_max,hero.get_node("LegL/ShinL/FootL").rotation.x)
	var idle_alive:=(head_max-head_min)>0.08 and foot_max>0.02
	var ok:=opposite and max_knee>0.4 and min_knee>=-0.001 and max_bob>0.02 and no_snap and rested and idle_alive
	print("LOCOMOTION opposite=",opposite," knee=",min_knee,"..",max_knee," bob=",max_bob," no_snap=",no_snap," rested=",rested," idle_alive=",idle_alive," head_range=",head_max-head_min," foot_tap=",foot_max)
	quit(0 if ok else 1)
