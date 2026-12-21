extends "res://tests/open_world_tower_arcade_room_smoke.gd"
## Isolated presentation contract on the real Title → Play → elevator route.
## Calls the animation explicitly: this test does not imply upstairs combat exists.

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
	return absf(area+hole.get_area()-9.0*21.0)<.001

func run_state(g)->Array:
	var actors:Array=[]
	for actor in g.wave_actors:
		actors.append([actor.get_instance_id(), int(actor.get_meta("hp"))])
	return [actors,g.wave_queue.duplicate(true),g.horde_spawned,g.wave,g.money,g.health]

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	for i in 1000:
		if not g.intro_playing and not g.wave_actors.is_empty() and not g.wave_queue.is_empty(): break
		await process_frame
	var baseline:=run_state(g)
	var player=g.player
	var hud=g.night_hud
	var lift=g.tower_lift
	if g.intro_playing or g.wave_actors.is_empty() or g.wave_queue.is_empty() or not is_instance_valid(lift):
		print("FAIL hatch setup: no playable wave or elevator")
		quit(1)
		return
	g.player.position=Vector3(14.5,0,84)
	if not (await ride(lift)) or not lift.upstairs:
		print("FAIL hatch: Arcade floor not reached")
		quit(1)
		return
	var hatch=g.tower_landing.get_node_or_null("ArcadeServiceHatch")
	if not is_instance_valid(hatch):
		print("FAIL hatch: missing in playable Arcade")
		quit(1)
		return
	var origin:Vector3=hatch.global_position
	var hinge=hatch.get_node("LidHinge")
	var anchors_ok:bool=origin.distance_to(Vector3(59.5,0,76))<.01 and hatch.spawn_anchor().y<origin.y-1.0 and hatch.walkout_anchor().z>origin.z+.8
	var opening:bool=cutout_ok()
	var closed:bool=is_zero_approx(hinge.rotation.x)
	hatch.open_lid()
	for i in 9: await process_frame
	var midway:float=absf(hinge.rotation.x)
	hatch.open_lid()
	for i in 45: await process_frame
	var opened:bool=midway>.005 and midway<1.4 and absf(hinge.rotation.x)>1.4
	# Cross the footprint using the normal joystick controller, not a teleport.
	var entered:bool=await walk(g,hatch.walkout_anchor())
	var crossed:bool=await walk(g,origin+Vector3(0,0,-.9))
	var y_ok:bool=absf(player.position.y-origin.y)<.05
	hatch.fold_lid()
	hatch.fold_lid()
	for i in 50: await process_frame
	var folded:bool=is_zero_approx(hinge.rotation.x)
	hatch.open_lid()
	for i in 10: await process_frame
	hatch.reset_closed()
	for i in 45: await process_frame
	var reset:bool=is_zero_approx(hinge.rotation.x)
	var unchanged:bool=run_state(g)==baseline
	var returned:bool=await walk(g,Vector3(57.2,0,84))
	var down:bool=await ride(lift)
	var preserved:bool=run_state(g)==baseline and player==g.player and hud==g.night_hud and g==current_scene and not lift.upstairs and not hatch.is_visible_in_tree()
	print("HATCH floor_opening=",opening," anchors=",anchors_ok," closed=",closed," opened=",opened," crossed=",entered and crossed and y_ok," folded=",folded," reset=",reset," unchanged_wave=",unchanged," returned=",returned and down and preserved)
	quit(0 if opening and anchors_ok and closed and opened and entered and crossed and y_ok and folded and reset and unchanged and returned and down and preserved else 1)
