extends RefCounted
## Solo-only weighted shell follows the actual articulated foot and bite drivers.
static var shell:ArrayMesh
static var binds:Skin

static func equip(dog:Node3D)->bool:
	if dog.has_meta(&"hound_rig"): return true
	var rig:=Skeleton3D.new()
	rig.name="FirehoundSkeleton"
	var drivers:Array[Node3D]=[]
	var names:=["Chest","Head","Jaw","Tail"]
	var paths:=["Chest","Chest/Head","Chest/Head/Jaw","Chest/Tail"]
	for i in 4:
		names.append_array(["Leg%d"%i,"Lower%d"%i,"Paw%d"%i])
		var leg:="Chest/Leg%d"%i
		paths.append_array([leg,leg+"/Lower",leg+"/Lower/Paw"])
	for i in names.size():
		var node:=dog.get_node_or_null(paths[i]) as Node3D
		if not node:
			rig.free()
			return false
		rig.add_bone(names[i])
		var parent:=drivers.find(node.get_parent())
		if parent>=0: rig.set_bone_parent(i,parent)
		rig.set_bone_rest(i,node.transform)
		drivers.append(node)
	rig.reset_bone_poses()
	if not shell: shell=preload("res://levels/open_world_firehound_weighted_mesh.gd").build(rig)
	if not shell or not shell.get_surface_count():
		rig.free()
		return false
	if not binds: binds=rig.create_skin_from_rest_transforms()
	var mesh:=MeshInstance3D.new()
	mesh.name="WeightedCoat"
	mesh.mesh=shell
	mesh.skin=binds
	mesh.skeleton=NodePath("..")
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.custom_aabb=AABB(Vector3(-.6,-.2,-1.1),Vector3(1.2,1.6,2.5))
	dog.add_child(rig)
	rig.add_child(mesh)
	dog.get_node("Chest/CharredCoat").hide()
	dog.get_node("Chest/Head/ScorchedMuzzle").hide()
	for path in ["Chest/Tail","Chest/Leg0","Chest/Leg1","Chest/Leg2","Chest/Leg3"]:
		for n in dog.get_node(path).find_children("*","MeshInstance3D",true,false): n.hide()
	dog.set_meta(&"hound_rig",rig)
	dog.set_meta(&"hound_mesh",mesh)
	dog.set_meta(&"hound_drivers",drivers)
	dog.set_meta(&"weighted_sync",sync.bind(dog))
	preload("res://levels/open_world_firehound_face.gd").apply(dog)
	sync(dog)
	return true

static func sync(dog:Node3D)->void:
	var rig:Skeleton3D=dog.get_meta(&"hound_rig")
	var drivers:Array=dog.get_meta(&"hound_drivers")
	for i in drivers.size():
		var pivot:Node3D=drivers[i]
		rig.set_bone_pose_position(i,pivot.position)
		rig.set_bone_pose_rotation(i,pivot.quaternion)
