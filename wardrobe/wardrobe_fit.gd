extends Node
## Cosmetic meshes attach to the existing rigid combat bones. No rig, camera,
## stats, held items, or timings are modified.
const Profile=preload("res://wardrobe/wardrobe_profile.gd")
const MANUAL:=&"wardrobe_manual"
const CLASSIC:=&"wardrobe_classic"
const OWNED:=&"wardrobe_visual"

var actor:Node3D
var rig:Skeleton3D
var classic:Dictionary={}
var pieces:Dictionary={}
var state:Dictionary={}
var previous_styles:Dictionary={}
var preview:=false

static func install(target:Node3D,model_only:=false)->Node:
	var node:Node=load("res://wardrobe/wardrobe_fit.gd").new()
	node.name="WardrobeFit"
	node.preview=model_only
	target.add_child(node)
	node.configure(target)
	return node

func configure(target:Node3D)->void:
	actor=target
	rig=actor.get_node("CharacterSkeleton") as Skeleton3D
	for slot:String in Profile.SLOTS:
		classic[slot]=[]
		pieces[slot]=[]
	capture("Visual_Spine","top")
	capture("Visual_Head","head")
	for side:String in ["L","R"]:
		capture("Visual_Leg_"+side,"pants")
		capture("Visual_Shin_"+side,"pants")
		capture("Visual_Foot_"+side,"shoes")
	apply(Profile.read())

func capture(joint:String,slot:String)->void:
	var joint_node:Node=rig.get_node_or_null(joint)
	if joint_node==null:
		return
	for g:Node in joint_node.get_children():
		if not g is GeometryInstance3D or g.has_meta(OWNED) or g.has_meta("held_item"):
			continue
		if slot=="head" and not g is MultiMeshInstance3D:
			continue
		if slot in ["pants","shoes"]:
			var shoe:bool=joint.begins_with("Visual_Foot") or (joint.begins_with("Visual_Leg") and (g is MultiMeshInstance3D or (g as GeometryInstance3D).position.y<-0.36))
			if shoe!=(slot=="shoes"):
				continue
		if not g.has_meta(CLASSIC):
			g.set_meta(CLASSIC,g.visible)
		classic[slot].append(g)

func apply(next:Dictionary)->void:
	var was_manual:=bool(state.get("manual",false))
	state=next.duplicate(true)
	actor.set_meta(MANUAL,bool(state.manual))
	if was_manual!=bool(state.manual):
		for name_text:String in ["ShopReferenceOutfit","DayReferenceOutfit"]:
			var zone:=actor.get_node_or_null(name_text)
			if zone!=null and zone.has_method("refresh_visuals"):
				zone.call("refresh_visuals")
	if not state.manual:
		for slot:String in Profile.SLOTS:
			for item:GeometryInstance3D in classic[slot]:
				if preview or was_manual:
					item.visible=bool(item.get_meta(CLASSIC,false))
			for item:GeometryInstance3D in pieces[slot]:
				item.hide()
		# Returning to Auto while already inside a zone immediately restores
		# that location's authored outfit, including a selected shop accessory.
		if was_manual:
			for name_text:String in ["ShopReferenceOutfit","DayReferenceOutfit"]:
				var zone:=actor.get_node_or_null(name_text)
				if zone!=null and zone.has_method("refresh_visuals"):
					zone.call("refresh_visuals",true)
		return
	for slot:String in Profile.SLOTS:
		var index:int=int(state.styles[slot])
		for item:GeometryInstance3D in classic[slot]:
			item.visible=(slot=="head" and index==2) and bool(item.get_meta(CLASSIC,false))
		if not previous_styles.has(slot) or int(previous_styles[slot])!=index:
			for old:GeometryInstance3D in pieces[slot]:
				old.hide()
				# Leave the tree before queue_free: a queued node still owns
				# its name, so the rebuilt Wardrobe_<slot>_* part would be
				# auto-renamed @MultiMeshInstance3D@N and name lookups break.
				if old.get_parent()!=null:
					old.get_parent().remove_child(old)
				old.queue_free()
			pieces[slot].clear()
			build(slot,index)
			previous_styles[slot]=index
		for item:MultiMeshInstance3D in pieces[slot]:
			item.show()
			(item.material_override as StandardMaterial3D).albedo_color=state.colors[slot]

func b(a:Array,x:float,y:float,z:float,w:float,h:float,d:float,tone:=1.0)->void:
	# Angelo 2026-12-20: human proportions, wardrobe pieces slim with body.
	a.append([Transform3D(Basis.from_scale(Vector3(w*0.74,h,d*0.85)),Vector3(x*0.74,y,z*0.85)),Color(tone,tone,tone)])

## Photo direction (Angelo ref): main clothing volumes read round/puffy
## (hoodie torso, hood, cap dome, pant legs, shoe uppers), not blocky.
## A piece whose smallest side is a real volume (>=0.10) renders as a unit
## sphere scaled to the same bbox (ellipsoid, same joint/pos/size/color);
## thin details (zipper, stripes, brim, sole, glasses) are thin ellipsoids.
## Node names, slots, style indices and colors are unchanged, so lobby
## presets, host-validated IDs and saved profiles apply exactly as before.
const ROUND_MIN_SIDE:=0.10

func put(slot:String,joint:String,data:Array)->void:
	var round_data:Array=[]
	var flat_data:Array=[]
	for entry:Array in data:
		var size:Vector3=(entry[0] as Transform3D).basis.get_scale()
		if minf(size.x,minf(size.y,size.z))>=ROUND_MIN_SIDE:
			round_data.append(entry)
		else:
			flat_data.append(entry)
	_put_group(slot,joint,round_data,true)
	_put_group(slot,joint,flat_data,false)

func _put_group(slot:String,joint:String,data:Array,round_piece:bool)->void:
	if data.is_empty():
		return
	var mesh:=MultiMesh.new()
	# Flat details too: thin ellipsoid, never a square slab (foto Angelo).
	# Human clothing: torso/pant volumes are tapered cylinders, not eggs.
	if round_piece and slot=="top":
		var cap:=CapsuleMesh.new()
		cap.radius=0.5
		cap.height=1.0
		cap.radial_segments=12
		cap.rings=4
		mesh.mesh=cap
	elif round_piece and slot=="pants":
		var cyl:=CylinderMesh.new()
		cyl.top_radius=0.5
		cyl.bottom_radius=0.40
		cyl.height=1.0
		cyl.radial_segments=12
		mesh.mesh=cyl
	else:
		var sphere:=SphereMesh.new()
		sphere.radius=0.5
		sphere.height=1.0
		sphere.radial_segments=12 if round_piece else 10
		sphere.rings=6 if round_piece else 5
		mesh.mesh=sphere
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.use_colors=true
	mesh.instance_count=data.size()
	for i:int in range(data.size()):
		mesh.set_instance_transform(i,data[i][0])
		mesh.set_instance_color(i,data[i][1])
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.roughness=0.83
	var part:=MultiMeshInstance3D.new()
	part.name="Wardrobe_"+slot+("_round" if round_piece else "_flat")
	part.set_meta(OWNED,true)
	part.set_meta("wardrobe_round",round_piece)
	part.multimesh=mesh
	part.material_override=mat
	rig.get_node(joint).add_child(part)
	pieces[slot].append(part)

func build(slot:String,index:int)->void:
	var a:Array=[]
	match slot:
		"top":
			b(a,0,0.909,0.015,0.665,0.572,0.416)
			b(a,0,0.653,0.011,0.671,0.088,0.422,0.77)
			b(a,0,1.142,0.009,0.703,0.102,0.402,0.91)
			match index:
				0:
					b(a,0,1.13,0.255,0.431,0.226,0.201,0.69)
					b(a,0,1.20,0.348,0.354,0.082,0.067,0.97)
					b(a,0,1.035,0.317,0.276,0.090,0.082,0.88)
					b(a,0,0.743,-0.221,0.340,0.140,0.053,0.89)
				1:
					b(a,0,0.914,-0.210,0.035,0.530,0.030,0.55)
					for side:float in [-1.0,1.0]:
						b(a,side*0.166,0.924,-0.220,0.173,0.119,0.043,0.81)
						b(a,side*0.174,1.008,-0.232,0.194,0.040,0.052,1.12)
				_:
					b(a,0,1.115,-0.207,0.280,0.053,0.030,0.77)
					b(a,0,0.952,0.230,0.430,0.091,0.035,1.11)
			put(slot,"Visual_Spine",a)
			for side:String in ["L","R"]:
				a=[]
				b(a,0,0.004,0.064,0.226,0.252,0.370 if index!=2 else 0.288,0.96)
				if index!=2:
					b(a,0,-0.004,-0.110,0.220,0.236,0.109,0.79)
				put(slot,"Visual_Arm_"+side,a)
		"head":
			if index==0:
				b(a,0,0.300,0.011,0.560,0.140,0.500)
				b(a,0,0.427,0.003,0.540,0.065,0.502,1.09)
				b(a,0,0.250,-0.308,0.556,0.044,0.184,0.79)
				b(a,0,0.285,0.291,0.162,0.035,0.025,0.69)
			elif index==1:
				b(a,0,0.295,0.012,0.570,0.150,0.520)
				b(a,0,0.446,0.012,0.474,0.115,0.452,1.08)
				b(a,0,0.235,0.011,0.580,0.060,0.530,0.78)
				for x:float in [-0.23,-0.15,-0.07,0.01,0.09,0.17,0.25]:
					b(a,x,0.252,0.306,0.026,0.069,0.026,1.05)
			put(slot,"Visual_Head",a)
		"pants":
			for side:String in ["L","R"]:
				a=[]
				b(a,0,-0.215,-0.007,0.277,0.438,0.306)
				b(a,0,-0.421,-0.010,0.281,0.044,0.315,0.79)
				var sign_value:float=-1.0 if side=="L" else 1.0
				b(a,sign_value*0.136,-0.253,-0.008,0.023,0.330,0.210,0.72)
				if index==1:
					b(a,sign_value*0.156,-0.220,0.011,0.066,0.173,0.184,0.81)
					b(a,sign_value*0.178,-0.143,0.014,0.038,0.048,0.200,1.09)
				elif index==2:
					b(a,0,-0.325,-0.168,0.193,0.145,0.037,0.67)
				put(slot,"Visual_Leg_"+side,a)
				a=[]
				b(a,0,-0.15,0,0.22,0.37,0.24)
				b(a,0,-0.28,0,0.23,0.11,0.25,0.82)
				put(slot,"Visual_Shin_"+side,a)
		"shoes":
			for side:String in ["L","R"]:
				a=[]
				b(a,0,-0.510,-0.056,0.281,0.133 if index!=1 else 0.18,0.363)
				b(a,0,-0.579,-0.071,0.286,0.038,0.389,0.70 if index==1 else 1.3)
				b(a,0,-0.51,-0.209,0.226,0.079,0.071,0.86)
				if index==0:
					b(a,0,-0.445,0.013,0.275,0.061,0.306,0.77)
				elif index==2:
					b(a,0,-0.465,-0.119,0.197,0.026,0.112,1.33)
				put(slot,"Visual_Leg_"+side,a)
		"glasses":
			if index!=0:
				for side:float in [-1.0,1.0]:
					b(a,side*0.142,0.185,-0.285,0.222,0.132,0.039,0.61)
					b(a,side*0.142,0.185,-0.311,0.161 if index==1 else 0.125,0.092,0.026,1.13)
					if index==2:
						b(a,side*0.142,0.185,-0.311,0.175,0.062,0.026,1.13)
					b(a,side*0.273,0.187,-0.185,0.037,0.049,0.224,0.67)
				b(a,0,0.191,-0.299,0.128,0.037,0.052,0.69)
			put(slot,"Visual_Head",a)
