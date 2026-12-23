extends RefCounted
## A short, open rail-service road. All coordinates are world metres; the
## asphalt top remains at zero. Shared mesh batches, no lights/reflection probes.
const START_Z:=164.16
const END_Z:=169.75
const Yard:=preload("res://levels/open_world_service_yard.gd")
static func solids()->Array[AABB]:
	var boxes:Array[AABB]=[]
	for side in [-1,1]:
		for i in 3:
			var h:=.32+.09*(i%2)
			var mid:=Vector3(float(side)*(5.38+i*.09),h*.5,164.90+1.90*i)
			var size:=Vector3(.88,h,1.33)
			boxes.append(AABB(mid-size*.5,size))
		var post:=Vector3(float(side)*5.48,1.12,166.1)
		boxes.append(AABB(post-Vector3(.08,1.12,.09),Vector3(.16,2.24,.18)))
	return boxes

static func build(g:Node3D)->Node3D:
	var existing:=g.get_node_or_null("FrozenDepotApproach") as Node3D
	if existing:return existing
	var root:=Node3D.new()
	root.name="FrozenDepotApproach"
	g.add_child(root)
	var groups:Dictionary={}
	# Just below existing road surface at the 4 cm overlap; prevents z-fighting.
	Yard.put(groups,"road",Vector3(0,-.066,(START_Z+END_Z)*.5),Vector3(12,.13,END_Z-START_Z))
	for box in solids():
		Yard.put(groups,"steel" if box.size.y>1. else "snow",box.get_center(),box.size)
	for side in [-1,1]:
		var sx:=float(side)
		Yard.put(groups,"ice",Vector3(sx*3.38,.002,166.95),Vector3(2.10,.004,5.15))
		for i in 4:
			Yard.put(groups,"edge",Vector3(sx*1.79,.009,164.76+i*1.4),Vector3(.085,.009,.69))
		for i in 6:
			# Salt scattered in the shoulder; never lifts the walking surface.
			Yard.put(groups,"salt",Vector3(sx*(4.48+.10*(i%3)),.011,164.55+i*.86),Vector3(.22+.08*(i%2),.013,.18+i*.04))
		var bulb:="amber" if side==-1 else "cyan"
		Yard.put(groups,"steel",Vector3(sx*5.48,2.25,166.1),Vector3(.56,.16,.34))
		Yard.put(groups,bulb,Vector3(sx*5.48,2.23,165.91),Vector3(.44,.08,.035))
		# Broad, low-contrast broken glints on ice aimed back at this exact lamp.
		for i in 4:
			var t:float=i*.25
			Yard.put(groups,"gold_glint" if side==-1 else "blue_glint",Vector3(sx*(4.59-.86*t),.015,165.86-1.4*t),Vector3(.28-.14*t,.003,.20+.09*t))
	Yard.put(groups,"steel",Vector3(-5.48,1.66,165.97),Vector3(1.55,.64,.10))
	var palette:={"road":"2e3744","ice":"526d80","edge":"a5c7cc","steel":"263b49","salt":"a7bbca","snow":"b1c6d8","amber":"ffc37a","cyan":"9fe6ff","gold_glint":"87775f","blue_glint":"64869a"}
	for key in groups:
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=Color.from_string(palette[key],Color.GRAY)
		mat.roughness=.42 if key in ["ice","gold_glint","blue_glint"] else .83
		if key in ["amber","cyan"]:
			mat.emission_enabled=true
			mat.emission=mat.albedo_color
		var cube:=BoxMesh.new()
		cube.material=mat
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=cube
		batch.instance_count=groups[key].size()
		for i in batch.instance_count:batch.set_instance_transform(i,groups[key][i])
		var mesh:=MultiMeshInstance3D.new()
		mesh.name="Approach_"+str(key)
		mesh.multimesh=batch
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mesh)
	var sign:=Label3D.new()
	sign.name="DepotApproachSign"
	sign.text="FROZEN DEPOT\nRAIL ACCESS"
	sign.position=Vector3(-5.48,1.66,165.91)
	sign.rotation.y=PI
	sign.font_size=40
	sign.pixel_size=.0035
	sign.modulate=Color("#e0f0ff")
	root.add_child(sign)
	return root
