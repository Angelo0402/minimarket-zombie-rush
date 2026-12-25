extends SceneTree
## Headless topology + real camera orientation only. Does not validate pixels, GPU cost or phone FPS.
var errors:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,why:String)->void:
	if not ok:errors.append(why)
func near_source(lights:Array,at:Vector3,radius:float)->bool:
	for light:Light3D in lights:
		if light.global_position.distance_to(at)<radius:return true
	return false
func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	while g.intro_playing:await process_frame
	g.set_process(false)
	var lights:=g.find_children("*","Light3D",true,false)
	var street:Node3D=g.get_node("StreetWetLook")
	var wet:MeshInstance3D=street.get_node("WetAsphaltHighlights")
	var film:=wet.material_override as ShaderMaterial
	check(film.shader.resource_path=="res://lighting/wet_lane.gdshader" and wet.mesh.size==Vector2(28.5,21.5),"front material/coverage")
	var rx:=RegEx.new()
	rx.compile("post_reflect\\(world_pos,eye,vec3\\(([-0-9.]+),([-0-9.]+),([-0-9.]+)\\)\\)")
	var matched:=0
	for m in rx.search_all(film.shader.code):
		var src:=Vector3(float(m.get_string(1)),2*wet.global_position.y-float(m.get_string(2)),float(m.get_string(3)))
		if near_source(lights,src,.26):matched+=1
	check(matched==9,"expected 9 loaded scene lights at planar reflection sources; got %d"%matched)
	check(street.find_children("*","OmniLight3D",true,false).size()==3 and street.find_children("*","SpotLight3D",true,false).size()==2,"front light budget")
	check(g.get_node("OpenWorldNorth/StreetLightPool").get_child_count()==4 and not g.has_node("MercerNorthSkyline"),"north pool/legacy skyline")
	var market_floor_count:=0
	for node:MeshInstance3D in g.get_node("ReferenceMarketArt").find_children("*","MeshInstance3D",true,false):
		var m:=node.material_override as ShaderMaterial
		if m and m.shader.resource_path=="res://lighting/reference_market_floor.gdshader":
			check(m.get_shader_parameter("market_worn_finish")==true and "CAMERA_POSITION_WORLD" in m.shader.code and node.mesh.size.is_equal_approx(Vector3(14,.044,18)),"active shop floor")
			market_floor_count+=1
	check(market_floor_count==1,"single market floor")
	for at:Vector3 in [Vector3(2.30,3.14,-6.20),Vector3(2.30,3.14,0),Vector3(2.30,3.14,6),Vector3(0,3.47,5.25),Vector3(0,3.47,.05)]:
		check(near_source(lights,at,.02),"missing market practical "+str(at))
	var env:Environment=g.get_world_3d().environment
	check(env.background_mode==Environment.BG_SKY and env.fog_enabled and env.sky.sky_material.shader.resource_path=="res://lighting/street_night_sky.gdshader","active night sky")
	var outline_count:=0
	for actor in g.wave_actors:
		var mesh:=actor.get_meta(&"walker_mesh",null) as MeshInstance3D
		if mesh==null:continue
		for i in mesh.mesh.get_surface_count():
			var mat:=mesh.get_active_material(i)
			var outline:=mat.next_pass as ShaderMaterial if mat else null
			if outline and outline.shader.resource_path=="res://levels/open_world_zombie_outline.gdshader":
				var width:=float(outline.get_shader_parameter("outline_width"))
				check(width>0. and width<=.006 and "depth_test_disabled" not in outline.shader.code,"thin depth-tested outline")
				outline_count+=1
	check(outline_count>0,"live zombie with outline")
	var base_angle:float=g.player.rotation.y
	g.invert_look_y=false
	g.aim(Vector2(0,-100000))
	g.move_camera()
	var elevation:=rad_to_deg(asin(clampf(-g.camera.global_basis.z.y,-1,1)))
	check(absf(elevation-89.)<.1 and is_equal_approx(base_angle,g.player.rotation.y),"89 degree shoulder camera")
	var pool_total:=0
	var f2_active:=0
	g.player.position=Vector3(14.5,0,84)
	for id:int in [2,3,4,5,1]:
		var lift=g.tower_lift
		if not lift.request_floor(id):errors.append("lift F%d"%id);break
		for i in 140:
			await process_frame
			if not lift.riding:break
		var f2:Node3D=g.tower_landing.get_node("ArcadePracticalLightPool")
		var rows:Array[float]=[-8.,-4.,0.,4.,8.]
		var strip_lights:=f2.find_children("*","OmniLight3D",true,false)
		check(strip_lights.size()==4,"F2 pool budget")
		if id==2:
			# When an Arcade slot is reassigned eight metres away neither side
			# of the handoff may carry appreciable light. Check both directions.
			var handoffs:=0
			var peak:=0.
			for direction:float in [-1.,1.]:
				for boundary:float in [-4.,0.,4.]:
					f2.update_at(Vector3(0,0,boundary-.01*direction))
					var previous:Dictionary={}
					for lamp:OmniLight3D in strip_lights:
						previous[lamp]=Vector2(lamp.position.z,lamp.light_energy)
					f2.update_at(Vector3(0,0,boundary+.01*direction))
					for lamp:OmniLight3D in strip_lights:
						var old:Vector2=previous[lamp]
						if absf(lamp.position.z-old.x)>7.:
							handoffs+=1
							peak=maxf(peak,maxf(old.y,lamp.light_energy))
			print("Arcade lamp handoffs=",handoffs," peak energy at reassignment=",peak)
			check(handoffs>=6 and peak<.001,"F2 bright slot teleported between rows")
			f2.update_at(f2.to_local(g.player.global_position))
		for lamp:OmniLight3D in strip_lights:
			check(not lamp.shadow_enabled,"F2 strip shadow")
			if lamp.is_visible_in_tree():
				f2_active+=1
				check(id==2 and lamp.light_energy>0 and rows.has(lamp.position.z) and lamp.position.x in [0.,6.5] and is_equal_approx(lamp.position.y,3.02),"F2 strip source/visibility")
			else:check(is_zero_approx(lamp.light_energy),"inactive F2 strip leaked energy")
		for n:int in [3,4,5]:
			var room:Node3D=g.tower_floor_nodes[n]
			var fixtures:=room.find_children("*","OmniLight3D",true,false)
			check(fixtures.size()==2,"F%d budget"%n)
			var deck:MeshInstance3D=room.get_node("RelayDeck" if n==5 else "ServiceDeck")
			var surface:=deck.mesh.material as ShaderMaterial
			check(surface.shader.resource_path=="res://lighting/tower_upper_practical_wet.gdshader" and surface.get_shader_parameter("origin").is_equal_approx(room.global_position),"F%d local wet material"%n)
			for key:String in ["source_a","source_b"]:
				var pos:Vector3=room.to_global(surface.get_shader_parameter(key))
				check(near_source(fixtures,pos,.18),"F%d unmatched floor practical"%n)
			for light:OmniLight3D in fixtures:
				check(not light.shadow_enabled and light.is_visible_in_tree()==(n==id),"F%d inactive lamp leaking"%n)
				if light.is_visible_in_tree():pool_total+=1
	check(f2_active>0 and f2_active<=4,"active F2 pooled lamps")
	check(pool_total==6,"two active practicals per selected upper floor")
	print("PRACTICAL LIGHTING front matches=",matched," sky elevation=",elevation," outline surfaces=",outline_count," F2 active=",f2_active," upper active sum=",pool_total," errors=",errors)
	quit(0 if errors.is_empty() else 1)
