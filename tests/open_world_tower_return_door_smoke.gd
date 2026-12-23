extends SceneTree
# Standalone; --path <project> --headless --fixed-fps 60 --script <absolute-script-path>
func _initialize()->void:
	call_deferred("run")

func key(pressed:bool)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=KEY_E
	e.keycode=KEY_E
	e.pressed=pressed
	root.push_input(e,true)

func touch(pos:Vector2, pressed:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.index=0
	e.position=pos
	e.pressed=pressed
	root.push_input(e,true)

func choose_floor(l, floor_id:int)->bool:
	await process_frame
	if not l.selecting or l.riding:return false
	var b:Button=l.choices[floor_id-1]
	if not b.is_visible_in_tree() or b.disabled:return false
	var p:=b.get_global_transform_with_canvas()*(b.size*.5)
	touch(p,true);touch(p,false)
	await process_frame
	return l.riding and not l.selecting

func fail(msg:String)->void:
	print("FAIL tower physical input: ",msg)
	quit(1)

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	for i in 1000:
		if not g.intro_playing: break
		await process_frame
	var l=g.tower_lift
	var pid:int=g.player.get_instance_id()
	var hudid:int=g.night_hud.get_instance_id()
	var wave:int=g.wave
	# Seed only the street approach, never teleport between floors.
	g.player.position=Vector3(12,0,84)
	await process_frame
	key(true); key(false)
	if l.riding or l.selecting or l.upstairs: return fail("E from outside interaction range accepted")
	g.player.position=Vector3(14.5,0,84)
	await process_frame
	await process_frame
	if not l.action.is_visible_in_tree(): return fail("street action invisible")
	key(true); key(false)
	if not await choose_floor(l,2):return fail("E + raw floor 2 selection did not board")
	for i in 120: await process_frame
	if not l.upstairs or l.riding: return fail("E did not reach arcade")
	# Walk to the physical elevator doors, not the old arrival center.
	for i in 120:
		var local:Vector3=Basis(Vector3.UP,-g.yaw)*Vector3.LEFT
		g.stick=Vector2(local.x,local.z)
		await process_frame
		if g.player.position.x<=55.6: break
	g.stick=Vector2.ZERO
	if g.player.position.x>55.65: return fail("could not approach visible return panel")
	await process_frame
	if not l.in_range(): return fail("near physical return door but interaction unavailable at "+str(g.player.position))
	var p:Vector2=l.action.get_global_transform_with_canvas()* (l.action.size*.5)
	if not l.action.is_visible_in_tree(): return fail("no upstairs return UI")
	touch(p,true); touch(p,false)
	await process_frame
	if not await choose_floor(l,1):return fail("raw Android-style panel + floor 1 taps did not start return")
	touch(p,true); touch(p,false); key(true); key(false)
	for i in 120: await process_frame
	if l.upstairs or l.riding or l.curtain.visible: return fail("stuck or duplicate transition")
	for i in 180:
		var local:Vector3=Basis(Vector3.UP,-g.yaw)*Vector3.LEFT
		g.stick=Vector2(local.x,local.z)
		await process_frame
		if g.player.position.x<7.: break
	g.stick=Vector2.ZERO
	if g.player.position.x>=7.: return fail("street facade blocks outward movement")
	touch(p,true); touch(p,false)
	await process_frame
	if l.riding or l.upstairs or g!=current_scene or g.player.get_instance_id()!=pid or g.night_hud.get_instance_id()!=hudid or g.wave!=wave: return fail("stale touch or reset after exit")
	print("PASS tower physical input: E up, touch down, repeat rejected, street reached")
	quit(0)
