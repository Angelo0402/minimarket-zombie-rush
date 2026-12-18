extends SceneTree

const DT:=1.0/60.0
var g:Node3D
var checks:Dictionary={}

func _initialize()->void: call_deferred("run")

func touch(slot:int,p:Vector2,pressed:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.index=slot
	e.position=p
	e.pressed=pressed
	root.push_input(e,true)

func traverse_z(goal:float)->bool:
	var left:=root.get_visible_rect().size*Vector2(0.20,0.55)
	touch(6,left,true)
	for i in range(420):
		var delta:float=goal-g.player.position.z
		if absf(delta)<0.18:
			break
		var direction:=Vector3(0,0,signf(delta))
		if not g.top_down:
			direction=Basis(Vector3.UP,-g.yaw)*direction
		var drag:=InputEventScreenDrag.new()
		drag.position=left+Vector2(direction.x,direction.z)*100
		drag.index=6
		root.push_input(drag,true)
		g._process(DT)
	touch(6,left,false)
	return absf(g.player.position.z-goal)<0.18

func on_screen(p:Vector3)->bool:
	return not g.camera.is_position_behind(p) and root.get_visible_rect().has_point(g.camera.unproject_position(p))

func stencil_upright(stencil:Node3D)->bool:
	var glyph:Label3D=stencil.get_node("Destination")
	var p:=glyph.global_position
	var screen:Vector2=g.camera.unproject_position(p)
	var glyph_top:Vector2=g.camera.unproject_position(p+glyph.global_basis.y*0.20)
	var glyph_right:Vector2=g.camera.unproject_position(p+glyph.global_basis.x*0.30)
	return glyph_top.y<screen.y-0.1 and glyph_right.x>screen.x+0.1

func frame(top:bool,heading:float)->void:
	g.yaw=heading
	g.pitch=-0.055
	g.set_camera_mode(top)
	g.move_camera()
	g._process(DT)

func run()->void:
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	await process_frame
	g.intro_playing=false
	for a:Node3D in g.wave_actors: a.queue_free()
	g.wave_actors.clear()
	g.wave_queue.clear()
	g.wave_delay=-1.0
	var junction:Node3D=g.get_node("DayRiverfront/JunctionWayfinding")
	var north:Label3D=junction.get_node("TowardRiverfront")
	var south:Label3D=junction.get_node("TowardDowntown")
	var road_n:Node3D=junction.get_node("RiverfrontStencil")
	var road_s:Node3D=junction.get_node("DowntownStencil")
	checks["faces_approach_and_text_correct"]=north.global_basis.z.z < -0.99 and south.global_basis.z.z > 0.99 and north.text=="↑  RIVERFRONT" and south.text=="↑  DOWNTOWN"
	checks["both_stencils_truthful"]=road_n.get_meta("route_vector")==Vector3.BACK and road_s.get_meta("route_vector")==Vector3.FORWARD
	g.player.position=Vector3(0,0,191)
	frame(false,PI)
	checks["shoulder_north_sign_on_screen"]=on_screen(north.global_position)
	checks["shoulder_outbound_glyph_upright"]=stencil_upright(road_n)
	checks["shoulder_north_native_crossing"]=traverse_z(201) and g.get_meta("day_exterior_zone",0)==4
	frame(false,0)
	checks["shoulder_south_sign_on_screen"]=on_screen(south.global_position)
	checks["shoulder_return_glyph_upright"]=stencil_upright(road_s)
	checks["shoulder_south_native_crossing"]=traverse_z(191) and g.get_meta("day_exterior_zone",0)==3
	frame(true,PI)
	checks["topdown_north_stencil_on_screen"]=on_screen(road_n.global_position)
	checks["topdown_north_native_crossing"]=traverse_z(201) and g.get_meta("day_exterior_zone",0)==4
	frame(true,0)
	checks["topdown_south_stencil_on_screen"]=on_screen(road_s.global_position)
	checks["both_topdown_glyphs_upright"]=stencil_upright(road_n) and stencil_upright(road_s)
	checks["topdown_south_native_crossing"]=traverse_z(191) and g.get_meta("day_exterior_zone",0)==3
	checks["original_campaign_state_intact"]=g.district==1 and g.wave==1 and g.pistol_ammo==12
	g.queue_free()
	await process_frame
	await process_frame
	print("RIVERFRONT_JUNCTION ",JSON.stringify(checks))
	quit(1 if checks.values().has(false) else 0)
