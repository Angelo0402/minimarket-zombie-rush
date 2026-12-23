extends SceneTree
## Integration/walkability and camera sampling; headless tests do NOT measure reflected pixels.
var g
var errors:Array[String]=[]

func _initialize()->void: call_deferred("run")

func expect(result:bool,label:String)->void:
	if not result: errors.append(label)

func walk_to(p:Vector2)->bool:
	var target:=Vector3(p.x,0,p.y)
	for i in 1800:
		var old:Vector3=g.player.position
		if old.distance_to(target)<.005:return true
		var actual:Vector3=g.constrain_move(old,old.move_toward(target,.12))
		if actual.distance_squared_to(old)<.000001:return false
		g.player.position=actual
	return false

func check_film(path:String,pos:Vector3,size:Vector2,shader_path:String)->void:
	var n:=g.get_node_or_null(path) as MeshInstance3D
	expect(n!=null,path)
	if n==null:return
	var plane:=n.mesh as PlaneMesh
	expect(plane!=null and plane.size.is_equal_approx(size) and n.global_position.is_equal_approx(pos),path+" placement")
	expect(n.get_child_count()==0 and n.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,path+" must be cosmetic")
	if plane==null:return
	var mat:=plane.material as ShaderMaterial
	expect(mat!=null and mat.shader!=null and mat.shader.resource_path==shader_path,path+" material")
	if mat!=null and mat.shader!=null:
		var src:=mat.shader.code
		expect("CAMERA_POSITION_WORLD" in src and "depth_draw_never" in src,path+" perspective and depth")

func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	g=current_scene
	while g.intro_playing:await process_frame
	g.set_process(false)
	var hud=g.night_hud
	var player=g.player
	var wave:int=g.wave
	check_film("MercerBlockExpansion/ServiceRoadRainFilm",Vector3(0,-.048,41.601),Vector2(25.2,14.002),"res://lighting/market_block_wet.gdshader")
	check_film("MercerBlockExpansion/PlazaRainFilm",Vector3(0,.003,55.427),Vector2(25.2,13.65),"res://lighting/market_block_wet.gdshader")
	check_film("OpenWorldNorth/NorthWetStreet",Vector3(0,.019,87),Vector2(10.5,46),"res://lighting/north_street_wet.gdshader")
	check_film("OpenWorldNorth/NorthExtension_WetSheen",Vector3(0,.026,138),Vector2(10.5,52),"res://lighting/north_street_wet.gdshader")
	var boxes:Array=g.map_boxes.duplicate()
	var north:Node=g.get_node("OpenWorldNorth")
	var block:Node=g.get_node("MercerBlockExpansion")
	var counts:=[north.get_child_count(),block.get_child_count(),g.find_children("*","CollisionObject3D",true,false).size(),g.find_children("*","Light3D",true,false).size()]
	# Replace only the old end wall's center and add the two snowy sets.
	var earlier_boxes:=boxes.duplicate()
	for b in preload("res://levels/open_world_frozen_approach.gd").solids():earlier_boxes.erase(b)
	for b in preload("res://levels/open_world_frozen_depot.gd").solids():earlier_boxes.erase(b)
	var left:=AABB(Vector3(-16,0,164.1),Vector3(11.2,1.4,.35))
	var right:=AABB(Vector3(4.8,0,164.1),Vector3(11.2,1.4,.35))
	var barrier_index:=earlier_boxes.find(left)
	if barrier_index>=0 and earlier_boxes.has(right):
		earlier_boxes.erase(left)
		earlier_boxes.erase(right)
		earlier_boxes.insert(barrier_index,AABB(Vector3(-16,0,164.1),Vector3(32,1.4,.35)))
	expect(counts==[32,14,0,74] and boxes.size()==474 and earlier_boxes.size()==407 and hash(var_to_bytes(earlier_boxes))==951534970,"bounded geometry and lighting")
	for floor_id in range(2,8):
		for lamp:Light3D in g.tower_floor_nodes[floor_id].find_children("*","Light3D",true,false):
			expect(not lamp.is_visible_in_tree(),"upper lamp spilled onto street")
	var pool:=north.get_node_or_null("StreetLightPool")
	expect(pool!=null and pool.get_child_count()==4,"four pooled lamps")
	if pool!=null:
		for lamp in pool.get_children():
			expect(lamp is OmniLight3D and not lamp.shadow_enabled and lamp.omni_range<=8.51,"shadowless pool")
	g.player.position=Vector3(10.65,0,29)
	var cams:Array[Vector3]=[]
	for p:Vector2 in [Vector2(10.65,40),Vector2(10.65,51.6),Vector2(3.7,51.6),Vector2(3.7,60),Vector2(0,61.5),Vector2(0,87),Vector2(0,138),Vector2(0,158)]:
		expect(walk_to(p),"route "+str(p))
		g.move_camera()
		var cam:Camera3D=g.camera
		expect(cam==root.get_camera_3d() and cam.global_position.is_finite() and cam.global_position.y>0 and cam.global_position.distance_to(player.position)<8,"camera "+str(p))
		cams.append(cam.global_position)
	expect(walk_to(Vector2(0,193)) and not walk_to(Vector2(0,200)) and g.player.position.z>197.5 and g.player.position.z<=198.01,"depot route and far wall")
	expect(current_scene==g and g.wave==wave and g.player==player and g.night_hud==hud and boxes==g.map_boxes,"continuity")
	expect(counts==[north.get_child_count(),block.get_child_count(),g.find_children("*","CollisionObject3D",true,false).size(),g.find_children("*","Light3D",true,false).size()],"node counts stable")
	print("WET_TRANSITION camera samples=",cams," counts north/block/collision/light=",counts," map_boxes=",boxes.size()," errors=",errors)
	quit(0 if errors.is_empty() else 1)
