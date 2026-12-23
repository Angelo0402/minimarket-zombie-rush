extends "res://tests/open_world_tower_return_door_smoke.gd"
## Mobile joystick and elevator UI on the real game. Suppress spawns and enemy
## movement only for this geometry test; no repositioning during the F2 walk.
const Landing:=preload("res://levels/open_world_tower_landing.gd")
const Hatch:=preload("res://levels/open_world_arcade_hatch.gd")
var g
var errs:Array[String]=[]

func check(ok:bool,what:String)->void:
	if not ok:errs.append(what)

func go(goal:Vector3)->bool:
	var anchor:=root.get_visible_rect().size*Vector2(.30,.48)
	touch(anchor,true)
	var held:bool=g.touch_id==0
	var p:=anchor
	for i in 450:
		var world:Vector3=goal-g.player.position
		world.y=0
		if world.length()<.11:break
		var axis:=Basis(Vector3.UP,-g.yaw)*world.normalized()
		var e:=InputEventScreenDrag.new()
		e.index=0
		e.position=anchor+Vector2(axis.x,axis.z)*85
		e.relative=e.position-p
		p=e.position
		root.push_input(e,true)
		g._process(1./60.)
	touch(p,false)
	return held and g.player.position.distance_to(goal)<.11

func take(l,d:int)->bool:
	l._process(0.)
	if not l.action.is_visible_in_tree():return false
	var p:Vector2=l.action.get_global_transform_with_canvas()*(l.action.size*.5)
	touch(p,true);touch(p,false)
	if not await choose_floor(l,d):return false
	for i in 120:
		await process_frame
		if not l.riding:return l.floor==d
	return false

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	while g.intro_playing:await process_frame
	var lift=g.tower_lift
	var player=g.player
	var hud=g.night_hud
	var cam=g.camera
	var wave:int=g.wave
	var queued:Array=g.wave_queue.duplicate()
	g.set_process(false)
	g.horde_delay=999.
	for a in g.wave_actors:a.set_meta("speed",0.)
	g.player.position=Vector3(14.5,0,84)
	if not await take(lift,2):return fail("F2 start")
	for a in g.wave_actors:a.set_meta("swing",999.)
	var groups:Array=[[]]
	Landing.add_floor(groups)
	var bounds:=Rect2()
	var area:=0.
	for track:Transform3D in groups[0]:
		var size:=Vector2(track.basis.x.length(),track.basis.z.length())
		var tile:=Rect2(Vector2(track.origin.x,track.origin.z)-size*.5,size)
		bounds=tile if area==0. else bounds.merge(tile)
		area+=tile.get_area()
	check(bounds.size.is_equal_approx(Vector2(15.5,21)) and absf(area+Hatch.CUTOUT_SIZE.x*Hatch.CUTOUT_SIZE.y-15.5*21)<.001,"deck dimensions/cutout")
	check(go(Vector3(59.5,0,84.9)) and go(Vector3(66.8,0,84.9)),"cross island through gap")
	check(not go(Vector3(72,0,84.9)) and g.player.position.x>=69.90 and g.player.position.x<=70.052,"right wall")
	check(go(Vector3(66.7,0,84.9)) and go(Vector3(66.7,0,83.1)),"cabinet approach")
	check(not go(Vector3(69.4,0,83.1)) and g.player.position.x>68.15 and g.player.position.x<68.40,"new cabinet collision")
	check(go(Vector3(66.7,0,83.1)) and go(Vector3(66.7,0,84.9)) and go(Vector3(59.5,0,84.9)) and go(Vector3(57.2,0,84)),"walk to doors")
	for floor_id:int in [3,4,5]:
		if not await take(lift,floor_id):return fail("upper floor panel %d"%floor_id)
		var east:Vector3=g.constrain_move(player.position,Vector3(78,0,84))
		check(is_equal_approx(east.x,63.55) and not g.tower_floor_valid(Vector3(66.8,0,84.9)),"F%d old bounds"%floor_id)
		var wall:=false
		for box:AABB in g.tower_floor_solids():
			if absf(box.position.x-63.92)<.02 and box.size.z>20.:wall=true
		check(wall,"F%d physical east wall"%floor_id)
	if not await take(lift,1):return fail("street return")
	check(g==current_scene and g.camera==cam and g.player==player and g.night_hud==hud and g.wave==wave and g.wave_queue==queued,"same world/queue")
	check(g.player.position.distance_to(Vector3(14.5,0,84))<.2 and cam==root.get_camera_3d(),"street arrival/camera")
	print("ARCADE EXPANSION floor=",bounds.size," area (excludes hatch)=",area," errors=",errs)
	quit(0 if errs.is_empty() else 1)
