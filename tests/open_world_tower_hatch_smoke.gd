extends "res://tests/open_world_tower_arcade_room_smoke.gd"
## Production combat opens the hatch; movement and encounter state may advance outside transit.

const Landing:=preload("res://levels/open_world_tower_landing.gd")
const Hatch:=preload("res://levels/open_world_arcade_hatch.gd")

# CPU-side build data is available even with Godot's headless dummy renderer.
func cutout_ok()->bool:
	var groups:Array=[[]]
	Landing.add_floor(groups)
	var hole:=Rect2(Vector2(Hatch.LOCAL_CENTER.x,Hatch.LOCAL_CENTER.z)-Hatch.CUTOUT_SIZE*.5,Hatch.CUTOUT_SIZE)
	var area:=0.0
	if groups[0].size()!=4: return false
	for t:Transform3D in groups[0]:
		var dims:=Vector2(t.basis.x.length(),t.basis.z.length())
		var rect:=Rect2(Vector2(t.origin.x,t.origin.z)-dims*.5,dims)
		if rect.intersection(hole).get_area()>.0001: return false
		area+=rect.get_area()
	return absf(area+hole.get_area()-15.5*21.0)<.001

func run_state(g)->Array:
	var actors:Array=[]
	for actor in g.wave_actors:
		actors.append([actor.get_instance_id(), int(actor.get_meta("hp"))])
	return [actors,g.wave_queue.duplicate(true),g.horde_spawned,g.wave,g.money,g.health]

func pick_and_ride(g,dest:int)->bool:
	var lift=g.tower_lift
	var state:=run_state(g)
	for down in [true,false]:
		var key:=InputEventKey.new()
		key.keycode=KEY_E
		key.physical_keycode=KEY_E
		key.pressed=down
		root.push_input(key,true)
	if not lift.selecting or not lift.selector.visible or lift.riding:return false
	lift.choices[dest-1].pressed.emit()
	if not lift.riding:return false
	var covered:=false
	for i in 120:
		await process_frame
		if not lift.riding:break
		if run_state(g)!=state: return false
		covered=covered or (lift.floor==dest and lift.curtain.modulate.a>.9)
	return covered and not lift.riding and lift.floor==dest

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	for i in 1200:
		if not g.intro_playing and not g.wave_actors.is_empty() and not g.wave_queue.is_empty(): break
		await process_frame
	if g.intro_playing or g.wave_actors.is_empty() or g.wave_queue.is_empty() or not is_instance_valid(g.tower_lift):
		print("FAIL hatch setup: no playable wave or elevator")
		quit(1)
		return
	# Control reinforcements and incidental injury to audit the exact pre/post roster;
	# the real entry, animation and encounter updates still run during the visit.
	g.horde_delay=999.
	for actor in g.wave_actors: actor.set_meta("speed",0.)
	var baseline:=run_state(g)
	var player=g.player
	var hud=g.night_hud
	g.player.position=Vector3(14.5,0,84)
	var wave:int=g.wave
	var up:bool=await pick_and_ride(g,2)
	var hatch=g.tower_landing.get_node_or_null("ArcadeServiceHatch")
	if not up or not is_instance_valid(hatch):
		print("FAIL hatch: floor or hatch missing")
		quit(1)
		return
	for actor in g.wave_actors: actor.set_meta("swing",999.)
	var origin:Vector3=hatch.global_position
	var hinge=hatch.get_node("LidHinge")
	var anchors:bool=origin.distance_to(Vector3(59.5,0,76))<.01 and hatch.spawn_anchor().y<origin.y-1.0 and hatch.walkout_anchor().z>origin.z+.8
	var actual_entry:=false
	var opened:=false
	var folded:=false
	for i in 220:
		for a in g.wave_actors:
			if a.position.distance_to(origin)<.8 and a.has_meta(&"d1_ground_elapsed") and g.tower_actor_active(a):
				actual_entry=true
		opened=opened or (actual_entry and absf(hinge.rotation.x)>1.40)
		if opened and is_zero_approx(hinge.rotation.x):
			folded=true
			break
		await process_frame
	var entered:bool=await walk(g,hatch.walkout_anchor())
	var crossed:bool=await walk(g,origin+Vector3(0,0,-.9))
	var flat:bool=absf(player.position.y-origin.y)<.05
	var returned:bool=await walk(g,Vector3(55.6,0,84))
	var down:bool=await pick_and_ride(g,1)
	var preserved:bool=run_state(g)==baseline and player==g.player and hud==g.night_hud and g==current_scene and g.wave==wave and not hatch.is_visible_in_tree() and is_zero_approx(hinge.rotation.x)
	var passed:bool=up and cutout_ok() and anchors and actual_entry and opened and folded and entered and crossed and flat and returned and down and preserved
	print("HATCH playable: up=",up," bounds=",cutout_ok()," anchors=",anchors," actual_entry=",actual_entry," opened=",opened," folded=",folded," traversed=",entered and crossed and flat," return=",returned and down," preserved=",preserved," pass=",passed)
	quit(0 if passed else 1)
