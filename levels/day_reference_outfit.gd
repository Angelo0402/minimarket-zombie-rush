extends Node3D
## Cosmetic D1 outer-road costume. Humano2 arte PRUEBA: same ~7-head hero
## body as reference_character_art (tapered hoodie, backpack + orange
## straps, human shoulders/arms), yellow web cap sized to the human head.
## Capsule/cylinder/sphere parts only, no slabs or giant spheres.
## Existing drivers, weapon mounts and gameplay remain authoritative.
const FIT=preload("res://levels/reference_character_art.gd")
const FIRST_Z:=64.0
const LAST_Z:=194.0
const COAT:="#171b1f"
const YOKE:="#272d31"
const SEAM:="#363b3b"
const SHADOW:="#101417"
const SKIN:="#eda879"
const PACK:="#202329"
const PACK_LIGHT:="#2c3038"
const ORANGE:="#e8641e"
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

static func r(p:Array,shape:String,x:float,y:float,z:float,w:float,h:float,d:float,c:String,rx:=0.0,ry:=0.0,rz:=0.0)->void:
	# Authored at true human size (hero2 proportions); no slim-factor hack.
	FIT.rpart(p,shape,x,y,z,w,h,d,c,rx,ry,rz)

func create_web_cap(root:Node3D)->void:
	# Sixteen-sided fitted shell with cap seams and custom inked web texture.
	# Humano2: radii wrap the human head (skull 0.19 wide, top local y~0.45),
	# not the old chibi block head.
	var shape:=ArrayMesh.new()
	var vertices:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var idx:=PackedInt32Array()
	var radii:=[Vector3(0.112,0.365,0.118),Vector3(0.118,0.405,0.122),Vector3(0.112,0.445,0.118),Vector3(0.088,0.475,0.095), Vector3(0.045,0.495,0.048), Vector3(0.0,0.50,0.0)]
	var rows:=[0.0,0.29,0.57,0.80,0.95,1.0]
	for j in range(radii.size()):
		var rr:Vector3=radii[j]
		for n in range(17):
			var theta:=TAU*float(n)/16.0
			var xn:=cos(theta)
			var zn:=sin(theta)
			var vtx:=Vector3(signf(xn)*pow(absf(xn),0.55)*rr.x,rr.y,signf(zn)*pow(absf(zn),0.55)*rr.z)
			# Exposed face opening; base falls a little lower across the back and sides.
			vtx.y+=(-0.022*maxf(zn,0.0)+0.030*maxf(-zn,0.0))*(1.0-float(rows[j]))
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
	var m:=CapsuleMesh.new()
	m.radius=0.5; m.height=1.0; m.radial_segments=10; m.rings=4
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
	# Shallow visor and stitched side / small lip-kiss tattoo on the human
	# neck (head-local y~0.13, back-right), visible from the shoulder cam.
	r(a,"sphere",0,0.385,-0.145,0.20,0.028,0.11,"#d1a332")
	r(a,"sphere",0,0.378,-0.19,0.17,0.016,0.035,"#282320")
	r(a,"sphere",0.052,0.135,0.048,0.034,0.02,0.012,"#9f323c")
	r(a,"sphere",0.042,0.145,0.052,0.016,0.012,0.012,"#bc3b48")
	r(a,"sphere",0.062,0.145,0.052,0.016,0.012,0.012,"#bc3b48")
	r(a,"sphere",0.052,0.122,0.05,0.028,0.01,0.01,"#b93441")
	FIT.rounded(cap,"day_hero2_cap_and_neck_ink",a,"PlayerRounded_")
	var hoodie:=part(spine,"DayBlackHoodie")
	a=[]
	# Same tapered torso as the hero builder: neck, traps, deltoids,
	# chest -> waist -> hem, hood roll, pouch, backpack, orange straps.
	r(a,"cylinder",0,1.45,0,0.11,0.26,0.115,"#c98a5e")
	for s in [-1.0,1.0]:
		r(a,"capsule",s*0.13,1.39,0.01,0.24,0.11,0.20,COAT,0,0,-s*0.38)
		r(a,"sphere",s*0.225,1.355,-0.01,0.155,0.175,0.185,COAT)
		r(a,"sphere",s*0.225,1.405,-0.01,0.13,0.09,0.16,YOKE)
	r(a,"cylinder",0,1.32,0,0.43,0.17,0.25,COAT)
	r(a,"cylinder",0,1.19,0,0.405,0.32,0.255,COAT)
	r(a,"cylinder",0,1.04,0,0.365,0.27,0.235,COAT)
	r(a,"cylinder",0,0.91,0,0.33,0.23,0.215,COAT)
	r(a,"cylinder",0,0.80,0,0.355,0.15,0.23,SHADOW)
	r(a,"cylinder",0,0.70,0,0.345,0.19,0.23,"#262727")
	for i in range(5):
		var hx:=-0.14+float(i)*0.07
		r(a,"capsule",hx,1.43-absf(hx)*0.35,0.145,0.085,0.13,0.09,SHADOW,0.35,0,hx*2.4)
	r(a,"sphere",0,1.30,0.15,0.30,0.24,0.11,SHADOW)
	r(a,"sphere",0,1.375,0.145,0.24,0.13,0.08,YOKE)
	r(a,"sphere",0,0.885,-0.105,0.24,0.15,0.07,YOKE)
	for s in [-1.0,1.0]:
		r(a,"capsule",s*0.105,0.90,-0.125,0.03,0.11,0.03,SHADOW,0,0,s*0.55)
		r(a,"capsule",s*0.045,1.20,-0.135,0.022,0.16,0.022,"#cfd3d8",0.08,0,s*0.10)
		r(a,"sphere",s*0.052,1.115,-0.14,0.03,0.045,0.03,ORANGE)
		r(a,"capsule",s*0.16,1.37,-0.02,0.06,0.30,0.035,ORANGE,1.35,0,0)
		r(a,"capsule",s*0.125,1.13,-0.14,0.058,0.44,0.035,ORANGE,0,0,-s*0.06)
		r(a,"sphere",s*0.125,0.96,-0.15,0.07,0.06,0.04,SHADOW)
		r(a,"capsule",s*0.085,1.02,0.315,0.05,0.38,0.03,ORANGE)
		r(a,"capsule",s*0.175,0.95,0.20,0.07,0.20,0.13,PACK_LIGHT)
	r(a,"capsule",0,1.06,0.215,0.325,0.47,0.175,PACK)
	r(a,"sphere",0,1.27,0.21,0.29,0.16,0.16,PACK)
	r(a,"sphere",0,0.86,0.215,0.30,0.15,0.16,PACK)
	r(a,"sphere",0,1.20,0.285,0.27,0.20,0.07,PACK_LIGHT)
	r(a,"sphere",0,0.96,0.30,0.23,0.25,0.065,PACK_LIGHT)
	r(a,"capsule",0,1.375,0.20,0.16,0.035,0.04,PACK_LIGHT,0,0,1.57)
	r(a,"capsule",0,0.90,0.32,0.24,0.045,0.03,ORANGE,0,0,1.57)
	r(a,"sphere",-0.07,1.20,0.325,0.09,0.05,0.02,ORANGE)
	FIT.rounded(hoodie,"day_hero2_black_hooded_pullover",a,"PlayerRounded_")
	left_mount=rig.get_node("Visual_Arm_L")
	right_mount=rig.get_node("Visual_Arm_R")
	for side in ["L","R"]:
		var s:=-1.0 if side=="L" else 1.0
		var sleeve:=part(rig.get_node("Visual_Arm_"+side),"DaySleeve")
		if side=="L":
			left_sleeve=sleeve
		a=[]
		# Human upper-arm sleeve on the aim pose, same offsets as hero.
		r(a,"sphere",-s*0.075,0.38,-0.045,0.15,0.17,0.16,COAT)
		r(a,"capsule",-s*0.085,0.32,-0.10,0.14,0.36,0.15,COAT,0.85,0,s*0.12)
		r(a,"cylinder",-s*0.055,0.21,-0.235,0.125,0.10,0.13,SHADOW,0.85,0,0)
		r(a,"sphere",-s*0.05,0.185,-0.27,0.115,0.115,0.115,SHADOW)
		FIT.rounded(sleeve,"day_hero2_pullover_sleeve_"+side,a,"PlayerRounded_")
		var leg:=part(rig.get_node("Visual_Leg_"+side),"DayPants")
		a=[]
		# Tapered thigh only; hero shin/shoe stay (no full-length slab).
		r(a,"sphere",0,0.03,0,0.17,0.20,0.19,"#262727")
		r(a,"capsule",0,-0.155,0,0.165,0.37,0.185,"#262727")
		r(a,"sphere",0,-0.305,-0.015,0.135,0.14,0.15,SHADOW)
		r(a,"capsule",s*0.085,-0.12,-0.03,0.025,0.16,0.025,SEAM)
		FIT.rounded(leg,"day_hero2_dark_pants_"+side,a,"PlayerRounded_")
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
	# Humano2: human sleeve widths, hand target at the two-hand grip.
	var should_support:bool=active and not game.intro_playing and is_instance_valid(pistol) and pistol.visible
	left_sleeve.visible=active and not should_support
	support.visible=should_support
	if should_support:
		var start:=left_mount.to_global(Vector3(0.075,0.38,-0.045))
		var hand:=right_mount.to_global(Vector3(-0.20,0.10,-0.34))
		var elbow:=start.lerp(hand,0.52)+actor.global_basis*Vector3(-0.05,-0.16,-0.10)
		between(upper,start,elbow,0.135,0.145)
		between(fore,elbow,hand,0.105,0.115)
		palm.global_transform=Transform3D(right_mount.global_basis.scaled_local(Vector3(0.09,0.10,0.12)),hand)
