extends RefCounted
## D1 only: its front wall's solid parts, not its real openings.
## Maps a zombie's actual joint art to the wall before rendering. It never
## moves the encounter root, changes hit detection, or edits collision shapes.
## Angelo 2026-12-20 GIF: the guard only knew the doorway, so a zombie
## climbing the broken window had its art held on the street face and then
## teleported to the interior face when the root crossed the wall center
## (measured 2.26 local units in one frame = traspaso/pop). The guard now
## tests the actual solid boxes mirrored from main.build_room/build_street:
## door (|x|<1.43) and windows (x=+-3.9+-0.685, y 0.77..2.19) are openings
## the round silhouette passes through gradually; piers, sill, header,
## lintel, trim and side glass panes still stop the art.
const WALL_CENTER:=9.03
const HALF_OPEN:=1.43
const INTERIOR_FACE:=8.905
const STREET_FACE:=9.155
const HALF_WALL:=7.22
const SKIN:=0.008
const RANGE:=2.90
const WINDOW_CENTER_X:=3.9
# [center, size] per solid, mirroring main.gd front wall + street glass.
const SOLIDS:Array=[
	[Vector3(-2.3225,1.9,WALL_CENTER),Vector3(1.785,3.8,0.25)], # door pier L
	[Vector3(2.3225,1.9,WALL_CENTER),Vector3(1.785,3.8,0.25)], # door pier R
	[Vector3(-5.8975,1.9,WALL_CENTER),Vector3(2.625,3.8,0.25)], # corner pier L
	[Vector3(5.8975,1.9,WALL_CENTER),Vector3(2.625,3.8,0.25)], # corner pier R
	[Vector3(-3.9,0.385,WALL_CENTER),Vector3(1.37,0.77,0.25)], # window sill L
	[Vector3(3.9,0.385,WALL_CENTER),Vector3(1.37,0.77,0.25)], # window sill R
	[Vector3(-3.9,2.995,WALL_CENTER),Vector3(1.37,1.61,0.25)], # window header L
	[Vector3(3.9,2.995,WALL_CENTER),Vector3(1.37,1.61,0.25)], # window header R
	[Vector3(0,3.44,WALL_CENTER),Vector3(2.85,0.72,0.28)], # door lintel
	[Vector3(0,3.12,WALL_CENTER+0.18),Vector3(3.10,0.12,0.19)], # door trim top
	[Vector3(-1.46,1.54,WALL_CENTER+0.15),Vector3(0.13,3.12,0.16)], # trim L
	[Vector3(1.46,1.54,WALL_CENTER+0.15),Vector3(0.13,3.12,0.16)], # trim R
	[Vector3(-2.5075,1.48,WALL_CENTER+0.16),Vector3(1.415,1.42,0.09)], # glass L
	[Vector3(2.5075,1.48,WALL_CENTER+0.16),Vector3(1.415,1.42,0.09)], # glass R
	[Vector3(-5.2925,1.48,WALL_CENTER+0.16),Vector3(1.415,1.42,0.09)], # glass L2
	[Vector3(5.2925,1.48,WALL_CENTER+0.16),Vector3(1.415,1.42,0.09)], # glass R2
	[Vector3(-6.75,1.46,WALL_CENTER+0.18),Vector3(0.47,2.00,0.08)], # glass L3
	[Vector3(6.75,1.46,WALL_CENTER+0.18),Vector3(0.47,2.00,0.08)], # glass R3
]

static var shapes_by_kind:Dictionary={}

## Authored bone-local extents of the rounded zombie art (mirroring
## reference_character_art part sizes/positions, width factor per kind).
## The previous version read MultiMesh instance transforms back, but
## get_instance_transform returns identity in headless/capture runs
## (measured 2026-12-20), so every bone became a unit cube centered on
## the joint: the spine cube always overlapped the window sill and the
## art was held/teleported. Authored extents are deterministic on VM
## capture and on device, and match the real round silhouette.
static func collect_shapes(rig:Skeleton3D,kind:String)->Array:
	if shapes_by_kind.has(kind):
		return shapes_by_kind[kind]
	var w:=1.18 if kind=="brute" else 0.88 if kind=="runner" else 0.92
	var head_w:=1.10 if kind=="brute" else 0.96 if kind=="runner" else 1.0
	var extents:Dictionary={
		"Spine":[Vector3(0,0.86,0),Vector3(0.80*w,0.80,0.48)],
		"Head":[Vector3(0,0.14,0.02),Vector3(0.62*head_w,0.78,0.56)],
		"Arm_L":[Vector3(0,-0.14,0),Vector3(0.32*w,0.44,0.34*w)],
		"Arm_R":[Vector3(0,-0.14,0),Vector3(0.32*w,0.44,0.34*w)],
		"Forearm_L":[Vector3(0,-0.11,0),Vector3(0.24*w,0.42,0.26*w)],
		"Forearm_R":[Vector3(0,-0.11,0),Vector3(0.24*w,0.42,0.26*w)],
		"Hand_L":[Vector3(0,-0.11,0.05),Vector3(0.30*w,0.36,0.34)],
		"Hand_R":[Vector3(0,-0.11,0.05),Vector3(0.30*w,0.36,0.34)],
		"Leg_L":[Vector3(0,-0.16,0),Vector3(0.34*w,0.48,0.36*w)],
		"Leg_R":[Vector3(0,-0.16,0),Vector3(0.34*w,0.48,0.36*w)],
		"Shin_L":[Vector3(0,-0.15,0),Vector3(0.28*w,0.44,0.30*w)],
		"Shin_R":[Vector3(0,-0.15,0),Vector3(0.28*w,0.44,0.30*w)],
		"Foot_L":[Vector3(0,0,0.07),Vector3(0.30,0.24,0.50)],
		"Foot_R":[Vector3(0,0,0.07),Vector3(0.30,0.24,0.50)],
	}
	var shapes:Array=[]
	shapes.resize(rig.get_bone_count())
	shapes.fill(AABB())
	for i in rig.get_bone_count():
		var bone_name:=rig.get_bone_name(i)
		if extents.has(bone_name):
			var center:Vector3=extents[bone_name][0]
			var size:Vector3=extents[bone_name][1]
			shapes[i]=AABB(center-size*0.5,size)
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
		# Only art that actually overlaps a solid box (x/y and z) is held
		# back, and only to that box's own face. Art inside the door or
		# window opening overlaps no solid, so it crosses gradually with
		# the root instead of popping through the wall plane.
		for solid in SOLIDS:
			var center:Vector3=solid[0]
			var size:Vector3=solid[1]
			var box:=AABB(center-size*0.5,size)
			if b.end.x<=box.position.x or b.position.x>=box.end.x:
				continue
			if b.end.y<=box.position.y or b.position.y>=box.end.y:
				continue
			if b.end.z<=box.position.z or b.position.z>=box.end.z:
				continue
			shift=maxf(shift,box.end.z+SKIN-b.position.z if side>0.0 else b.end.z-(box.position.z-SKIN))
	return shift

static func guard(rig:Skeleton3D,poses:Array,kind:String)->Dictionary:
	var actor:=rig.get_parent() as Node3D
	var p:=actor.global_position
	if absf(p.z-WALL_CENTER)>RANGE or absf(p.x)>HALF_WALL+1.0:
		return {"weight":1.0,"local_offset":Vector3.ZERO}
	var side:=1.0 if p.z>=WALL_CENTER else -1.0
	var base:=actor.global_transform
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
	return {"weight":weight,"local_offset":base.basis.inverse()*Vector3(0,0,shift*side)}

static func needs_fall_redirect(actor:Node3D)->bool:
	var p:=actor.global_position
	var dz:=p.z-WALL_CENTER
	if absf(p.x)<=HALF_OPEN-0.28 or absf(p.x)>=HALF_WALL+0.25:
		return false
	if absf(absf(p.x)-WINDOW_CENTER_X)<=0.40:
		return false # centered in the broken window: falling through it is real
	var side:=1.0 if dz>=0.0 else -1.0
	var world_direction:=Basis(Vector3.UP,actor.rotation.y)*Vector3.FORWARD
	var reach:=1.86*absf(actor.scale.y)
	return absf(dz)-0.125<reach*(-world_direction.z*side)

static func fall_rotation(actor:Node3D)->Quaternion:
	var y:=actor.rotation.y
	var side:=1.0 if actor.global_position.z>=WALL_CENTER else -1.0
	var local_direction:=Basis(Vector3.UP,-y)*Vector3(0,0,side)
	return Quaternion(Vector3.UP,y)*Quaternion(Vector3.UP.cross(local_direction).normalized(),PI*0.49)
