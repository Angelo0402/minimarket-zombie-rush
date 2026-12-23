extends RefCounted
## Service-yard side of the boiler entrance. A bolted service hatch on the
## existing solid wall, not a freestanding collision volume or an automatic exit.
const INTERACT_AT:=Vector3(25.5,0,142.)
const RETURN_AT:=Vector3(25.5,0,141.35)
const FRAME_AT:=Vector3(25.5,0,143.63)
const Yard:=preload("res://levels/open_world_service_yard.gd")

static func build(game:Node3D)->Node3D:
	var existing:=game.get_node_or_null("BoilerServiceEntrance") as Node3D
	if existing:return existing
	var root:=Node3D.new()
	root.name="BoilerServiceEntrance"
	game.add_child(root)
	root.position=FRAME_AT
	var parts:Dictionary={}
	# Flush hatch panels and split seam, backed directly by existing yard wall.
	Yard.put(parts,"frame",Vector3(0,1.48,.04),Vector3(3.25,2.96,.17))
	for x in [-.72,.72]:
		Yard.put(parts,"steel",Vector3(x,1.32,-.097),Vector3(1.39,2.59,.14))
		for y in [.38,1.10,1.76]:
			Yard.put(parts,"frame",Vector3(x,y,-.174),Vector3(1.20,.06,.04))
	for x in [-1.39,1.39]:
		for y in [.25,.86,1.65,2.37]:
			Yard.put(parts,"amber",Vector3(x,y,-.174),Vector3(.09,.105,.05))
	Yard.put(parts,"amber",Vector3(.28,1.03,-.19),Vector3(.32,.08,.07))
	Yard.put(parts,"frame",Vector3(0,2.88,-.065),Vector3(3.17,.46,.18))
	Yard.put(parts,"lamp",Vector3(0,3.15,-.075),Vector3(1.25,.07,.15))
	var colors:={"frame":"202e34","steel":"607573","amber":"bd8238","lamp":"ffc373"}
	for k in parts:
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=Color.from_string(colors[k],Color.GRAY)
		mat.roughness=.76
		if k=="lamp":
			mat.emission_enabled=true
			mat.emission=mat.albedo_color
		var box:=BoxMesh.new()
		box.material=mat
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=box
		batch.instance_count=parts[k].size()
		for i in batch.instance_count:batch.set_instance_transform(i,parts[k][i])
		var mesh:=MultiMeshInstance3D.new()
		mesh.name="Hatch_"+str(k)
		mesh.multimesh=batch
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mesh)
	var sign:=Label3D.new()
	sign.name="BoltedDoorSign"
	sign.text="BOILER TUNNELS"
	sign.font_size=48
	sign.pixel_size=.0037
	sign.outline_size=3
	sign.modulate=Color("#ffe5b7")
	sign.position=Vector3(0,2.88,-.166)
	sign.rotation.y=PI
	root.add_child(sign)
	return root
