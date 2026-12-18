extends SceneTree
const DT:=1.0/60.0
var g:Node3D

func _initialize()->void: call_deferred("run")

func step_touch(p:Vector2,to:Vector2,pressed:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.index=5
	e.position=p
	e.pressed=pressed
	root.push_input(e,true)
	if pressed and p!=to:
		var d:=InputEventScreenDrag.new()
		d.index=5
		d.position=to
		root.push_input(d,true)

func route_to(goal:Vector2)->bool:
	var left:=root.get_visible_rect().size*Vector2(0.20,0.55)
	step_touch(left,left,true)
	for i in range(720):
		var delta:=goal-Vector2(g.player.position.x,g.player.position.z)
		if delta.length()<0.18:
			break
		var relative:=Vector3(delta.x,0,delta.y)
		if not g.top_down:
			relative=Basis(Vector3.UP,-g.yaw)*relative
		var d:=InputEventScreenDrag.new()
		d.index=5
		d.position=left+Vector2(relative.x,relative.z).normalized()*95.0
		root.push_input(d,true)
		g._process(DT)
	step_touch(left,left,false)
	return Vector2(g.player.position.x,g.player.position.z).distance_to(goal)<0.18

func frame(top:bool,yaw:float)->void:
	g.yaw=yaw
	g.pitch=-0.07
	g.set_camera_mode(top)
	g.move_camera()
	g._process(DT)

func in_view(p:Vector3)->bool:
	return not g.camera.is_position_behind(p) and root.get_visible_rect().has_point(g.camera.unproject_position(p))

func cover_signature()->String:
	var parts:=PackedStringArray()
	for box:AABB in g.map_boxes: parts.append(str(box))
	return "|".join(parts).sha256_text()

func run()->void:
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	await process_frame
	g.intro_playing=false
	for a:Node3D in g.wave_actors:
		a.queue_free()
	g.wave_actors.clear()
	g.wave_queue.clear()
	g.wave_delay=-1.0
	var desk:=g.get_node_or_null("DowntownMorning/RiveraRouteDesk")
	var baseline:=OS.get_cmdline_user_args().has("--baseline")
	var checks:Dictionary={}
	print("FRONTAGE_COLLISION ",g.map_boxes.size()," ",cover_signature())
	g.player.position=Vector3(0,0,175.8)
	frame(false,1.40)
	checks["street_to_desk_shoulder_touch"]=route_to(Vector2(-5.40,183.05)) and g.get_meta("day_exterior_zone",0)==3
	frame(false,1.40)
	if not baseline:
		var fascia:Label3D=desk.get_node("RouteDeskFascia")
		checks["signature_fascia_faces_walkway_and_in_view"]=fascia.text=="R4  ROUTE" and fascia.global_basis.z.x>0.99 and in_view(fascia.global_position)
		checks["distinct_timetable_and_static_art"]=desk.get_node("RiverfrontTimetable").text=="RIVERFRONT" and desk.find_children("*","MultiMeshInstance3D",false,false).size()>=5 and desk.find_children("*","CollisionObject3D",true,false).is_empty()
	checks["sidewalk_not_blocked"]=route_to(Vector2(-7.2,183.8))
	frame(true,0.0)
	if not baseline:
		var canopy:Label3D=desk.get_node("CanopyRoute")
		checks["overhead_canopy_route_marker"]=canopy.text=="R4" and in_view(canopy.global_position) and canopy.global_basis.z.y>0.99
	checks["topdown_route_continues_into_riverfront"]=route_to(Vector2(0,188.0)) and route_to(Vector2(0,202.0)) and g.get_meta("day_exterior_zone",0)==4
	checks["pharmacy_and_v48_signs_preserved"]=g.has_node("RiverfrontPharmacy") and g.has_node("DayRiverfront/JunctionWayfinding/TowardRiverfront")
	checks["preserves_carry_and_campaign_state"]=g.pistol_ammo==12 and g.district==1 and g.wave==1
	g.queue_free()
	await process_frame
	await process_frame
	print("RIVERA_FRONTAGE ",JSON.stringify(checks))
	quit(1 if checks.values().has(false) else 0)
