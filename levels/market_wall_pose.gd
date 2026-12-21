extends RefCounted
## D1 only: its front wall's two solid panels, not its real doorway.
## Maps a zombie's actual joint art to the wall before rendering. It never
## moves the encounter root, changes hit detection, or edits collision shapes.
const WALL_CENTER:=9.03
const HALF_OPEN:=1.43
const INTERIOR_FACE:=8.905
const STREET_FACE:=9.155
const HALF_WALL:=7.22
const SKIN:=0.008
const RANGE:=2.90

static var shapes_by_kind:Dictionary={}

static func collect_shapes(rig:Skeleton3D,kind:String)->Array:
	if shapes_by_kind.has(kind):
		return shapes_by_kind[kind]
	var shapes:Array=[]
	shapes.resize(rig.get_bone_count())
	shapes.fill(AABB())
	for n in rig.get_children():
		if not n is BoneAttachment3D:
			continue
		var bounds:=AABB()
		for art in n.get_children():
			if art is MeshInstance3D and art.mesh!=null and art.visible:
				var b:AABB=art.transform*art.mesh.get_aabb()
				bounds=bounds.merge(b) if bounds.has_volume() else b
			elif art is MultiMeshInstance3D and art.multimesh!=null and art.multimesh.mesh!=null and art.visible:
				var unit:AABB=art.multimesh.mesh.get_aabb()
				for i in art.multimesh.instance_count:
					var b:AABB=(art.transform*art.multimesh.get_instance_transform(i))*unit
					bounds=bounds.merge(b) if bounds.has_volume() else b
		shapes[n.bone_idx]=bounds
	shapes_by_kind[kind]=shapes
	return shapes

static func needed_shift(rig:Skeleton3D,shapes:Array,poses:Array,base:Transform3D,side:float,weight:float)->float:
	var worlds:Array[Transform3D]=[]
	var shift:=0.0
	for i in poses.size():
		var parent:=rig.get_bone_parent(i)
		var local:Transform3D=poses[i] if weight>=1.0 else rig.get_bone_rest(i).interpolate_with(poses[i],weight)
		var world:Transform3D=(base if parent<0 else worlds[parent])*local
		worlds.append(world)
		var local_shape:AABB=shapes[i]
		if not local_shape.has_volume():
			continue
		var b:AABB=world*local_shape
		var touches_panel:bool=(b.end.x>HALF_OPEN and b.position.x<HALF_WALL) or (b.position.x<-HALF_OPEN and b.end.x>-HALF_WALL)
		if touches_panel and b.position.y<3.81 and b.end.y>0.0:
			shift=maxf(shift,STREET_FACE+SKIN-b.position.z if side>0.0 else b.end.z-(INTERIOR_FACE-SKIN))
	return shift

static func guard(rig:Skeleton3D,poses:Array,kind:String)->Dictionary:
	var actor:=rig.get_parent() as Node3D
	if actor.get_meta(&"d1_window_crossing",false):
		return {"weight":1.0,"local_offset":Vector3.ZERO}
	var p:=actor.global_position
	if absf(p.z-WALL_CENTER)>RANGE or absf(p.x)>HALF_WALL+1.0:
		return {"weight":1.0,"local_offset":Vector3.ZERO}
	var side:=1.0 if p.z>=WALL_CENTER else -1.0
	var base:=actor.global_transform
	var actor_basis := base.basis
	base.basis = actor_basis.scaled_local(rig.scale)
	var shapes:=collect_shapes(rig,kind)
	var shift:=needed_shift(rig,shapes,poses,base,side,1.0)
	if shift<=0.0:
		return {"weight":1.0,"local_offset":Vector3.ZERO}
	var weight:=1.0
	if shift>0.06:
		# Continue a recoil/swing only as far as the wall permits. Translating
		# the full two-meter animation excursion would lose the combat anchor.
		var rest_shift:=needed_shift(rig,shapes,poses,base,side,0.0)
		var max_shift:=rest_shift+0.055
		var lo:=0.0
		var hi:=1.0
		for i in 5:
			var mid:float=(lo+hi)*0.5
			if needed_shift(rig,shapes,poses,base,side,mid)<=max_shift:
				lo=mid
			else:
				hi=mid
		weight=lo
		shift=needed_shift(rig,shapes,poses,base,side,weight)
	return {"weight":weight,"local_offset":actor_basis.inverse()*Vector3(0,0,shift*side)}

static func needs_fall_redirect(actor:Node3D)->bool:
	var p:=actor.global_position
	var dz:=p.z-WALL_CENTER
	if absf(p.x)<=HALF_OPEN-0.28 or absf(p.x)>=HALF_WALL+0.25:
		return false
	var side:=1.0 if dz>=0.0 else -1.0
	var world_direction:=Basis(Vector3.UP,actor.rotation.y)*Vector3.FORWARD
	var reach:=1.86*absf(actor.scale.y)
	return absf(dz)-0.125<reach*(-world_direction.z*side)

static func fall_rotation(actor:Node3D)->Quaternion:
	var y:=actor.rotation.y
	var side:=1.0 if actor.global_position.z>=WALL_CENTER else -1.0
	var local_direction:=Basis(Vector3.UP,-y)*Vector3(0,0,side)
	return Quaternion(Vector3.UP,y)*Quaternion(Vector3.UP.cross(local_direction).normalized(),PI*0.49)
