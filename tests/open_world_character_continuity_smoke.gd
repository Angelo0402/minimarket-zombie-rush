extends "res://tests/open_world_tower_arcade_room_smoke.gd"
## Verify the selected imported model, its materials, and its rig survive real area transitions.
const Chars:=preload("res://characters/angelo/angelo_characters.gd")

func enabled_under_player(node:Node3D,player:Node3D)->bool:
	# Near-wall camera masking may hide the complete Player root momentarily.
	# A cosmetic replacement would instead change visibility within that root.
	var cursor:Node=node
	while cursor!=null and cursor!=player:
		if cursor is Node3D and not cursor.visible:
			return false
		cursor=cursor.get_parent()
	return cursor==player

func avatar_state(player:Node3D,avatar:Node3D)->Array:
	var stack:Array[Node]=[player]
	var visible_model:Array=[]
	var stray:=0
	var held:=0
	while not stack.is_empty():
		var n:Node=stack.pop_back()
		for child in n.get_children(): stack.append(child)
		if not (n is GeometryInstance3D) or not enabled_under_player(n,player): continue
		var a:Node=n
		var equipment:=false
		while a!=null and a!=player:
			if a.has_meta("held_item"):
				equipment=true
				break
			a=a.get_parent()
		if equipment:
			held+=1
			continue
		if avatar.is_ancestor_of(n) or n==avatar:
			var material_ids:Array=[]
			if n is MeshInstance3D and n.mesh:
				for i in n.mesh.get_surface_count():
					var m:Material=n.get_active_material(i)
					material_ids.append(m.get_instance_id() if m else 0)
			visible_model.append([String(avatar.get_path_to(n)),n.get_instance_id(),material_ids])
			continue
		stray+=1
	return [visible_model,stray,held]

func create_run():
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	for i in 1000:
		if not g.intro_playing: break
		await process_frame
	return g

func run()->void:
	var failures:Array[String]=[]
	for id in Chars.PLAYABLE_IDS:
		Chars.select(id)
		var g=await create_run()
		var p:Node3D=g.player
		var avatar:=p.get_meta("angelo_character",null) as Node3D if p.has_meta("angelo_character") else null
		if not is_instance_valid(avatar) or String(avatar.get_meta("character_id",""))!=id:
			failures.append(id+": selected model missing")
			continue
		var rig:=Chars.skeleton_of(avatar)
		var base:=avatar_state(p,avatar)
		if rig==null or rig.get_bone_count()!=42 or base[0].is_empty() or base[1]!=0 or base[2]==0:
			failures.append(id+": invalid starting visual")
			continue
		# Stage near existing boundaries, then cross with gameplay stick input.
		p.position=Vector3(0,0,10.25)
		var market:bool=await walk(g,Vector3(0,0,7.95))
		var intact:=market and avatar_state(p,avatar)==base
		p.position=Vector3(0,0,62.0)
		var street:bool=await walk(g,Vector3(0,0,65.0))
		intact=intact and street and avatar_state(p,avatar)==base
		p.position=Vector3(7.5,0,84)
		var lobby:bool=await walk(g,Vector3(9.5,0,84))
		intact=intact and lobby and avatar_state(p,avatar)==base
		p.position=Vector3(14.5,0,84)
		var up:bool=await ride(g.tower_lift)
		intact=intact and up and g.tower_lift.upstairs and avatar_state(p,avatar)==base
		var down:bool=await ride(g.tower_lift)
		intact=intact and down and not g.tower_lift.upstairs and current_scene==g and g.player==p and p.get_meta("angelo_character")==avatar and Chars.skeleton_of(avatar)==rig and avatar_state(p,avatar)==base
		print("OUTFIT id=",id," market=",market," north=",street," tower=",lobby," arcade=",up," return=",down," unchanged=",intact)
		if not intact: failures.append(id+": model changed or area traversal failed")
	print("OUTFIT_CONTINUITY failures=",failures)
	quit(0 if failures.is_empty() else 1)
