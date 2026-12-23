extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g = current_scene
	while g.intro_playing:await process_frame
	var market = g.get_node_or_null("ReferenceMarketArt")
	var uses := 0
	var correct := false
	for n in g.find_children("*","MeshInstance3D",true,false):
		var material := n.material_override as ShaderMaterial
		if not material or not material.shader or not material.shader.resource_path.ends_with("/reference_market_floor.gdshader"):
			continue
		uses += 1
		correct = n.get_parent()==market and n.visible and n.mesh is BoxMesh and n.mesh.size.is_equal_approx(Vector3(14.0,0.044,18.0)) and n.position.is_equal_approx(Vector3(0,-0.022,0)) and material.get_shader_parameter("market_worn_finish")==true
	var lights := g.find_children("*","Light3D",true,false).size()
	var collision_hash := hash(var_to_bytes(g.map_boxes))
	# Preserve the prior exact geometry while admitting three new Metro-access bounds.
	var earlier_boxes:Array=g.map_boxes.duplicate()
	for b in preload("res://levels/open_world_metro_entry.gd").solids():earlier_boxes.erase(b)
	var ok: bool = g.district==1 and uses==1 and correct and lights==68 and g.map_boxes.size()==407 and collision_hash==951534970 and earlier_boxes.size()==404 and hash(var_to_bytes(earlier_boxes))==3751155918
	for id in range(2,8):
		for light:Light3D in g.tower_floor_nodes[id].find_children("*","Light3D",true,false):
			ok=ok and not light.is_visible_in_tree()
	var initial:Vector3=g.player.position
	for target in [Vector3(0,0,7.8), Vector3(3.5,0,7.8), Vector3(3.5,0,3.5)]:
		for i in 1200:
			var diff:Vector3=target-g.player.position
			diff.y=0
			if diff.length()<.2: break
			var local:Vector3=Basis(Vector3.UP,-g.yaw)*diff.normalized()
			g.stick=Vector2(local.x,local.z)
			await process_frame
		ok=ok and g.player.position.distance_to(target)<.25
	g.stick=Vector2.ZERO
	print("TILE from=",initial," to=",g.player.position," uses=",uses," finish=",correct," lights=",lights," boxes=",g.map_boxes.size()," collision=",collision_hash," pass=",ok)
	quit(0 if ok else 1)
