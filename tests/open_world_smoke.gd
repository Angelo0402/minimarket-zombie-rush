extends SceneTree

func _initialize()->void:
	call_deferred("run")

func frames(count:int)->void:
	for i in range(count):
		await process_frame

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await frames(4)
	var title:Node=current_scene
	var button:Button=title.find_child("OpenWorldButton",true,false) as Button
	var title_ok:bool=is_instance_valid(button) and button.text=="OPEN WORLD" and title.play.text=="PLAY"
	change_scene_to_file("res://levels/open_world.tscn")
	await frames(8)
	var g:Node=current_scene
	var loaded:bool=is_instance_valid(g) and g.get("open_world")==true and g.get("night_district")==true
	var world:Node=g.find_child("OpenWorld",true,false) if loaded else null
	var stream:Node=g.find_child("OpenWorldStream",true,false) if loaded else null
	var shop:Node=g.find_child("Minimarket",true,false) if loaded else null
	var lod_nodes:=0
	if is_instance_valid(world):
		lod_nodes=_count_ranged(world)
	var start:Vector3=g.player.position if loaded else Vector3.ZERO
	if loaded:
		g.player.position=g.constrain_move(g.player.position,g.player.position+Vector3(18,0,0))
	var moved:bool=loaded and g.player.position.x>start.x+4.0
	var far_ok:bool=loaded and g.constrain_move(Vector3.ZERO,Vector3(400,0,0)).x<130.0
	var spawned:bool=loaded and is_instance_valid(g.night_combat) and g.wave_actors.size()>0
	var campaign_untouched:bool=load("res://levels/night_district.tscn")!=null and load("res://main.tscn")!=null
	var ok:bool=title_ok and loaded and is_instance_valid(world) and is_instance_valid(stream) and is_instance_valid(shop) and lod_nodes>=40 and moved and far_ok and spawned and campaign_untouched
	print("OPEN WORLD SMOKE ",ok," title=",title_ok," loaded=",loaded," lod=",lod_nodes," moved=",moved," far=",far_ok," spawned=",spawned," actors=",g.wave_actors.size() if loaded else -1)
	quit(0 if ok else 1)

func _count_ranged(node:Node)->int:
	var n:=0
	if node is GeometryInstance3D:
		var geo:=node as GeometryInstance3D
		if geo.visibility_range_end>0.0 or geo.visibility_range_begin>0.0:
			n+=1
	for child in node.get_children():
		n+=_count_ranged(child)
	return n
