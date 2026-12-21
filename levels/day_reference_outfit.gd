extends Node3D
## Cosmetic D1 outer-road costume. Night modelos arte PRUEBA: rounded ellipsoids, no square slabs. Existing drivers, weapon mounts and gameplay remain authoritative.
const FIT=preload("res://levels/reference_character_art.gd")
const FIRST_Z:=64.0
const LAST_Z:=194.0
const COAT:="#171b1f"
const YOKE:="#272d31"
const SEAM:="#363b3b"
const SHADOW:="#101417"
const SKIN:="#eda879"
var game:Node3D
var actor:Node3D
var active:=false
var classic:Array[GeometryInstance3D]=[]
var overlays:Array[Node3D]=[]
var left_sleeve:Node3D
var left_mount:Node3D
var right_mount:Node3D
var support:Node3D
var upper:MeshInstance3D
var fore:MeshInstance3D
var palm:MeshInstance3D

static func install(g:Node3D,target:Node3D)->Node3D:
	var outfit:=load("res://levels/day_reference_outfit.gd").new() as Node3D
	outfit.name="DayReferenceOutfit"
	outfit.process_priority=94
	target.add_child(outfit)
	outfit.configure(g,target)
	return outfit

func part(mount:Node3D,label:String,hide_base:=true)->Node3D:
	if hide_base:
		for n in mount.get_children():
			if not n is GeometryInstance3D or not n.visible or n.has_meta("held_item"):
				continue
			# Keep rounded skin/eyes/hair base; replace hair detail batches only.
			if mount.name=="Visual_Head" and not n is MultiMeshInstance3D:
				continue
			classic.append(n)
	var node:=Node3D.new()
	node.name=label
	node.hide()
	mount.add_child(node)
	overlays.append(node)
	return node

static func v(p:Array,x:float,y:float,z:float,w:float,h:float,d:float,c:String)->void:
	# Angelo 2026-12-20: human proportions, outfit slim with body.
	FIT.block(p,x*0.74,y,z*0.85,w*0.74,h,d*0.85,c)

func create_web_cap(root:Node3D)->void:
	# Sixteen-sided fitted shell with cap seams and custom inked web texture.
	# Squared radius wraps the existing block head without altering its scale or face.
	var shape:=ArrayMesh.new()
	var vertices:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var idx:=PackedInt32Array()
	var radii:=[Vector3(0.328,0.157,0.296),Vector3(0.335,0.27,0.302),Vector3(0.332,0.406,0.302),Vector3(0.214,0.478,0.206), Vector3(0.056,0.515,0.052), Vector3(0.0,0.521,0.0)]
	var rows:=[0.0,0.29,0.57,0.80,0.95,1.0]
	for j in range(radii.size()):
		var r:Vector3=radii[j]
		for n in range(17):
			var theta:=TAU*float(n)/16.0
			var xn:=cos(theta)
			var zn:=sin(theta)
			var vtx:=Vector3(signf(xn)*pow(absf(xn),0.19)*r.x,r.y,signf(zn)*pow(absf(zn),0.19)*r.z)
			# Exposed face opening; base falls a little lower across the back and sides.
			vtx.y+=(-0.062*maxf(zn,0.0)+0.085*maxf(-zn,0.0))*(1.0-float(rows[j]))
			vertices.append(vtx)
			uv.append(Vector2(float(n)/16.0,rows[j]))
	for j in range(radii.size()-1):
		for n in range(16):
			var a:=j*17+n
			var b:=a+1
			var c:=a+17
			var d:=c+1
			idx.append_array(PackedInt32Array([a,c,b,b,c,d]))
	var data:Array=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=vertices
	data[Mesh.ARRAY_TEX_UV]=uv
	data[Mesh.ARRAY_INDEX]=idx
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var surf:=SurfaceTool.new()
	surf.create_from(shape,0)
	surf.generate_normals()
	var finish:Mesh=surf.commit()
	var cap:=MeshInstance3D.new()
	cap.name="YellowWebShell"
	cap.mesh=finish
	var ink:=ShaderMaterial.new()
	ink.shader=preload("res://levels/day_web_cap.gdshader")
	cap.material_override=ink
	root.add_child(cap)

func cosmetic_box(parent:Node3D,key:String,color:Color)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.name=key
	var m:=SphereMesh.new()
	m.radius=0.5; m.height=1.0; m.radial_segments=12; m.rings=6
	node.mesh=m
	var material:=StandardMaterial3D.new()
	material.albedo_color=color
	material.roughness=0.91
	node.material_override=material
	parent.add_child(node)
	return node

func configure(g:Node3D,target:Node3D)->void:
	game=g
	actor=target
	var rig:=actor.get_node("CharacterSkeleton") as Skeleton3D
	var head:=rig.get_node("Visual_Head") as Node3D
	var spine:=rig.get_node("Visual_Spine") as Node3D
	var cap:=part(head,"YellowWebCap")
	create_web_cap(cap)
	var a:Array=[]
	# Shallow visor and stitched side / small lip-kiss tattoo, visible on back-right cheek of neck.
	v(a,0,0.251,-0.29,0.509,0.043,0.142,"#d1a332")
	v(a,0,0.240,-0.373,0.460,0.023,0.044,"#282320")
	v(a,0.241,-0.035,0.258,0.087,0.036,0.009,"#9f323c")
	v(a,0.218,-0.017,0.261,0.032,0.019,0.012,"#bc3b48")
	v(a,0.255,-0.017,0.261,0.035,0.019,0.012,"#bc3b48")
	v(a,0.242,-0.046,0.259,0.065,0.016,0.010,"#b93441")
	v(a,0.245,-0.031,0.263,0.056,0.007,0.009,"#72282b")
	FIT.rounded_blocks(cap,"day_cap_and_neck_ink",a,"PlayerRounded_")
	var hoodie:=part(spine,"DayBlackHoodie")
	a=[]
	v(a,0,0.906,0.015,0.697,0.576,0.429,COAT)
	v(a,0,1.117,0.017,0.731,0.170,0.418,YOKE)
	v(a,0,0.647,0.019,0.640,0.109,0.414,SHADOW)
	# Lowered hood cups the upper back instead of covering the cap or neck mark.
	v(a,0,1.142,0.237,0.437,0.195,0.209,SHADOW)
	v(a,0,1.192,0.322,0.365,0.080,0.081,YOKE)
	v(a,0,1.054,0.331,0.320,0.147,0.083,YOKE)
	v(a,0,0.991,0.318,0.235,0.054,0.061,COAT)
	v(a,0,1.153,0.375,0.210,0.078,0.027,SHADOW)
	for side in [-1.0,1.0]:
		v(a,side*0.154,1.126,0.369,0.058,0.126,0.032,SEAM)
		v(a,side*0.319,0.888,0.239,0.016,0.253,0.020,SEAM)
	v(a,0,0.727,-0.214,0.330,0.131,0.050,YOKE)
	FIT.rounded_blocks(hoodie,"day_black_hooded_pullover",a,"PlayerRounded_")
	left_mount=rig.get_node("Visual_Arm_L")
	right_mount=rig.get_node("Visual_Arm_R")
	for side in ["L","R"]:
		var sleeve:=part(rig.get_node("Visual_Arm_"+side),"DaySleeve")
		if side=="L":
			left_sleeve=sleeve
		a=[]
		v(a,0,0.0,0.041,0.226,0.231,0.339,YOKE)
		v(a,0,-0.011,-0.081,0.214,0.215,0.121,COAT)
		v(a,0,-0.020,-0.143,0.218,0.217,0.059,SHADOW)
		v(a,0,-0.025,-0.220,0.179,0.179,0.123,SKIN)
		FIT.rounded_blocks(sleeve,"day_pullover_sleeve",a,"PlayerRounded_")
		var leg:=part(rig.get_node("Visual_Leg_"+side),"DayPants")
		a=[]
		v(a,0,-0.231,-0.007,0.264,0.473,0.312,"#262727")
		v(a,0,-0.467,-0.030,0.272,0.056,0.337,SHADOW)
		v(a,0,-0.521,-0.050,0.276,0.133,0.367,"#1c2021")
		v(a,0,-0.581,-0.051,0.276,0.039,0.374,"#303431")
		FIT.rounded_blocks(leg,"day_dark_pants",a,"PlayerRounded_")
	support=Node3D.new()
	support.name="DaySupportArm"
	add_child(support)
	support.hide()
	upper=cosmetic_box(support,"UpperSleeve",Color(YOKE))
	fore=cosmetic_box(support,"ForeSleeve",Color(COAT))
	palm=cosmetic_box(support,"SupportHand",Color(SKIN))

func between(node:Node3D,a:Vector3,b:Vector3,width:float,depth:float)->void:
	var direction:=b-a
	var length:=direction.length()
	if length<0.001:
		return
	node.global_transform=Transform3D(Basis.looking_at(direction,Vector3.UP).scaled_local(Vector3(width,depth,length)),a.lerp(b,0.5))

func _process(_dt:float)->void:
	refresh_visuals()

func refresh_visuals(force:=false)->void:
	var manual:=bool(actor.get_meta("wardrobe_manual",false))
	var z:=actor.global_position.z
	var next:=not manual and z>=FIRST_Z and z<=LAST_Z
	if next!=active or (force and next):
		active=next
		for n in classic:
			n.visible=not active
		for n in overlays:
			n.visible=active
	var pistol:Node3D=game.pistol_mesh
	# The already-raised arcade pistol may be held with a support hand; no
	# bone driver, shot origin, camera or attack state is ever changed.
	var should_support:bool=active and not game.intro_playing and is_instance_valid(pistol) and pistol.visible
	left_sleeve.visible=active and not should_support
	support.visible=should_support
	if should_support:
		var start:=left_mount.global_position
		var hand:=right_mount.to_global(Vector3(-0.106,-0.036,-0.218))
		var elbow:=start.lerp(hand,0.52)+actor.global_basis*Vector3(-0.046,-0.12,-0.18)
		between(upper,start,elbow,0.192,0.212)
		between(fore,elbow,hand,0.170,0.187)
		palm.global_transform=Transform3D(right_mount.global_basis.scaled_local(Vector3(0.139,0.139,0.155)),hand)
