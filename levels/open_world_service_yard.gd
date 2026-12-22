extends RefCounted
## Compact freight yard. All substantial props share their visible and collision bounds.
static func solids()->Array[AABB]:
	return [
		AABB(Vector3(15.9,0,129),Vector3(18.1,2.1,.25)),
		AABB(Vector3(15.9,0,143.75),Vector3(18.1,2.1,.25)),
		AABB(Vector3(33.75,0,129),Vector3(.25,3.8,15)),
		AABB(Vector3(23,0,129.4),Vector3(6.2,2.55,2.45)),
		AABB(Vector3(18,0,140.8),Vector3(4.8,2.2,2.45)),
		AABB(Vector3(29.6,0,141.1),Vector3(2.5,1.15,1.85))
	]

static func put(groups:Dictionary,k:String,p:Vector3,s:Vector3)->void:
	if not groups.has(k): groups[k]=[]
	groups[k].append(Transform3D(Basis.from_scale(s),p))

static func build(_g,root:Node3D)->void:
	var groups:Dictionary={}
	var palette:={"floor":"323a48","iron":"47515c","rust":"9b5440","teal":"406f76","wood":"91704f","stripe":"cca35b","dark":"29333b","lamp":"ffd494"}
	put(groups,"floor",Vector3(25,-.055,136.5),Vector3(18.2,.1,15))
	var pieces:=solids()
	for i in pieces.size():
		var b:=pieces[i]
		put(groups,["iron","iron","iron","rust","teal","wood"][i],b.get_center(),b.size)
		if i in [3,4]:
			var face:=b.end.z if i==3 else b.position.z
			for j in 12:
				put(groups,"dark",Vector3(b.position.x+.2+j*(b.size.x-.4)/11,b.size.y*.50,face),Vector3(.055,b.size.y-.18,.045))
	for i in 9:
		put(groups,"stripe",Vector3(17+i*1.9,.009,132.85),Vector3(.8,.012,.085))
	for i in 2:
		var z:=133.5+i*5.5
		put(groups,"dark",Vector3(33.71,1.49,z),Vector3(.08,2.9,4.4))
		for j in 9:
			put(groups,"iron",Vector3(33.65,.23+j*.28,z),Vector3(.055,.06,4.28))
		put(groups,"lamp",Vector3(33.64,3.18,z),Vector3(.12,.12,1.15))
	for key in groups:
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color.from_string(palette[key],Color.GRAY)
		m.roughness=.84
		if key=="lamp":
			m.emission_enabled=true
			m.emission=m.albedo_color
		var cube:=BoxMesh.new()
		cube.material=m
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=cube
		batch.instance_count=groups[key].size()
		for j in batch.instance_count: batch.set_instance_transform(j,groups[key][j])
		var node:=MultiMeshInstance3D.new()
		node.name="ServiceYard_"+str(key)
		node.multimesh=batch
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(node)
