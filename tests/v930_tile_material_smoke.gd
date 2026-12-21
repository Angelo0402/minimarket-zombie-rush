extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g = current_scene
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
	var ok: bool = g.district==1 and uses==1 and correct and lights==36 and g.map_boxes.size()==350 and collision_hash==1899042332
	print("TILE uses=",uses," finish=",correct," lights=",lights," collision=",collision_hash," pass=",ok)
	quit(0 if ok else 1)
