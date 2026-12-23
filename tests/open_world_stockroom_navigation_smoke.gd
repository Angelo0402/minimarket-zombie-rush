extends SceneTree
const Room=preload("res://levels/open_world_window_stockroom.gd")
var g
var errors:Array[String]=[]
func _initialize():run.call_deferred()
func ck(v:bool,label:String)->void:
	if not v:errors.append(label)
func walk(to:Vector3)->bool:
	for i in 800:
		var p:Vector3=g.player.position
		if p.distance_to(to)<.012:return true
		var q:Vector3=g.constrain_move(p,p.move_toward(to,.06))
		if p.distance_to(q)<.0001:return false
		g.player.position=q
	return false
func meshes()->Array:
	var ids:Array=[]
	for m in g.player.find_children("*","MeshInstance3D",true,false):
		if m.is_visible_in_tree():ids.append([m.get_instance_id(),m.mesh.get_instance_id() if m.mesh else 0])
	return ids
func run():
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	for i in 1000:
		if not g.intro_playing and not g.wave_queue.is_empty():break
		await process_frame
	var hud=g.night_hud
	var hero=g.player
	var wave:int=g.wave
	var queue:Array=g.wave_queue.duplicate()
	var art:=meshes()
	if not g.has_node("RightWindowStockroom") or not "d1_windows" in g or g.d1_windows.size()!=2:
		print("STOCKROOM_NAV FAIL no mounted room/window pair")
		quit(1)
		return
	var right=g.d1_windows[1]
	g.player.position=Vector3(0,0,16.1)
	for dest:Vector3 in [Vector3(0,0,12.6),Vector3(0,0,7.8),Vector3(3.9,0,7.8)]:
		ck(walk(dest),"market entrance/approach "+str(dest))
	ck(right.in_range(),"inside/right repair range")
	ck(not walk(Vector3(3.9,0,10.7)) and not Room.contains(g.player.position),"facade must block player")
	g.player.position=Vector3(3.9,0,7.8)
	ck(walk(Vector3(0,0,7.8)) and walk(Vector3(0,0,16.1)),"return through central door")
	ck(walk(Vector3(0,0,23.5)),"parking lane blocked")
	g.player.position=Vector3(3.9,0,13.)
	ck(not walk(Vector3(3.9,0,10.5)) and g.player.position.z>11.95,"rear not solid")
	g.player.position=Vector3(1.8,0,10.6)
	ck(not walk(Vector3(4.4,0,10.6)) and g.player.position.x<2.5,"side not solid")
	for endpoints in [[Vector3(3.9,1.4,13),Vector3(3.9,1.4,10.7)],[Vector3(1.8,1.4,10.6),Vector3(4.4,1.4,10.6)]]:
		var hit:Dictionary=g.nearest_contact(endpoints[0],endpoints[1],true)
		ck(hit.kind==1 and hit.t>0 and hit.t<1,"solid bullet trace")
	ck(g.night_hud==hud and g.player==hero and art==meshes() and not art.is_empty() and g.wave==wave and g.wave_queue==queue,"state or visible skin changed navigating")
	g.player.position=Vector3(0,0,18.5)
	for w in g.d1_windows:w.routed_wave=g.wave # both assigned their allowed opening
	var reject:=Vector3(4.4,0,10.7)
	ck(g.HORDE_SITES.has(reject) and Room.contains(reject) and not g.horde_site_clear(reject),"generic spawn not excluded")
	ck(not right.can_route("walker"),"right route should be unavailable")
	var e:Dictionary=g.d1_reinforcement_site(reject,true,"walker")
	ck(not e.site.is_finite() or not Room.contains(e.site),"fallback still inside stockroom")
	var count:int=g.wave_actors.size()
	g.wave_queue.assign(["walker","runner"])
	g.horde_seen_waits=2
	g.horde_delay=0.0
	g.update_horde(.1)
	var added:bool=g.wave_actors.size()==count+1 and g.wave_queue==["runner"]
	ck(added,"no live generic walker/order")
	if added:
		var actor:Node3D=g.wave_actors.back()
		ck(actor.get_meta("kind")=="walker" and not Room.contains(actor.position) and right.actor!=actor,"generic walker materialized in annex")
	print("STOCKROOM_NAV ", "PASS" if errors.is_empty() else str(errors)," visible_meshes=",art.size()," default_rejected=",not g.horde_site_clear(reject)," queue=",g.wave_queue)
	quit(0 if errors.is_empty() else 1)
