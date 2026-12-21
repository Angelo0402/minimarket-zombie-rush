extends RefCounted
## Decorative rounded parts mounted to existing joints. No driver or hitbox
## changes. Hero = humano2 builder below (photo identity, ~7 heads);
## zombies keep their rounded builder. Never square slabs.

static var palette:Dictionary={}
static var unit:SphereMesh

static func mat(g:Node3D,hex:String,glow:=0.0)->Material:
	var key:="%s/%s"%[hex,glow]
	if not palette.has(key):
		palette[key]=g.mat(Color(hex),0.76,glow)
	return palette[key]

static func detail(g:Node3D,joint:Node3D,hex:String,blocks:Array,glow:=0.0)->void:
	if unit==null:
		unit=SphereMesh.new()
		unit.radius=0.5; unit.height=1.0; unit.radial_segments=12; unit.rings=6
	var mesh:=MultiMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.mesh=unit
	mesh.instance_count=blocks.size()
	for i in range(blocks.size()):
		var item:Array=blocks[i]
		var p:Vector3=item[0]
		var d:Vector3=item[1]
		mesh.set_instance_transform(i,Transform3D(Basis.from_scale(d),p))
	var display:=MultiMeshInstance3D.new()
	display.multimesh=mesh
	display.material_override=mat(g,hex,glow)
	display.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	joint.add_child(display)

static func apply(g:Node3D,rig:Skeleton3D,zombie:bool,kind:String)->void:
	var head:Node3D=rig.get_node("Visual_Head")
	var spine:Node3D=rig.get_node("Visual_Spine")
	if not zombie:
		decorate_hero(g,rig)
		return
	decorate_zombie(g,rig,kind)

## A single cached MultiMesh for each styled joint. Colors packed per instance so
## stains, clothing and pixels do not each cost a new draw. Eyes are separate.
static var zombie_batches:Dictionary={}
static var voxel_material:StandardMaterial3D

static func block(out:Array,x:float,y:float,z:float,w:float,h:float,d:float,color:String)->void:
	out.append([Vector3(x,y,z),Vector3(w,h,d),Color(color)])

static func rounded_blocks(joint:Node3D,key:String,parts:Array,prefix:="ZombieRounded_")->void:
	# Authored [pos,size,Color] blocks become ellipsoid spheres: same
	# coords/colors/extents, round silhouette, one batched draw per joint.
	var rounded_parts:Array=[]
	for item in parts:
		rounded_parts.append(["sphere",item[0],item[1],item[2],Vector3.ZERO])
	rounded(joint,key,rounded_parts,prefix)

static func voxel(joint:Node3D,key:String,parts:Array)->void:
	rounded_blocks(joint,key,parts)

## Visual2 (Angelo photo 2026-12-20): normal zombies use rounded primitive
## silhouettes on the existing 15-bone skeleton. No GLB exists in the base
## for zombies, and no paid/copied asset is introduced. Parts are batched
## per joint/shape with instance colors, so the rounder read does not turn
## every finger/tear into its own draw call. The rooftop boss keeps its
## previously authored construction uniform and scale.
static var rounded_meshes:Dictionary={}
static var rounded_batches:Dictionary={}
static var rounded_material:StandardMaterial3D

static func rounded_mesh(shape:String)->PrimitiveMesh:
	if rounded_meshes.has(shape):
		return rounded_meshes[shape]
	var mesh:PrimitiveMesh
	if shape=="capsule":
		var capsule:=CapsuleMesh.new()
		capsule.radius=0.5
		capsule.height=1.0
		capsule.radial_segments=10
		capsule.rings=4
		mesh=capsule
	elif shape=="cylinder":
		var cylinder:=CylinderMesh.new()
		cylinder.top_radius=0.5
		cylinder.bottom_radius=0.5
		cylinder.height=1.0
		cylinder.radial_segments=12
		mesh=cylinder
	else:
		var sphere:=SphereMesh.new()
		sphere.radius=0.5
		sphere.height=1.0
		sphere.radial_segments=12
		sphere.rings=6
		mesh=sphere
	rounded_meshes[shape]=mesh
	return mesh

static func rpart(out:Array,shape:String,x:float,y:float,z:float,w:float,h:float,d:float,color:String,rx:=0.0,ry:=0.0,rz:=0.0)->void:
	out.append([shape,Vector3(x,y,z),Vector3(w,h,d),Color(color),Vector3(rx,ry,rz)])

static func rounded(joint:Node3D,key:String,parts:Array,prefix:="ZombieRounded_")->void:
	if rounded_material==null:
		rounded_material=StandardMaterial3D.new()
		rounded_material.vertex_color_use_as_albedo=true
		rounded_material.roughness=0.84
	for shape in ["sphere","capsule","cylinder"]:
		var selected:Array=[]
		for part in parts:
			if String(part[0])==shape:
				selected.append(part)
		if selected.is_empty():
			continue
		var cache_key:String=key+"/"+shape
		if not rounded_batches.has(cache_key):
			var mm:=MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.use_colors=true
			mm.mesh=rounded_mesh(shape)
			mm.instance_count=selected.size()
			for i in range(selected.size()):
				var part:Array=selected[i]
				var basis:=Basis.from_euler(part[4])*Basis.from_scale(part[2])
				mm.set_instance_transform(i,Transform3D(basis,part[1]))
				mm.set_instance_color(i,part[3])
			rounded_batches[cache_key]=mm
		var batch:=MultiMeshInstance3D.new()
		batch.name=prefix+shape
		batch.multimesh=rounded_batches[cache_key]
		batch.material_override=rounded_material
		batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		joint.add_child(batch)

static func yellow_eyes(g:Node3D,head:Node3D,key:String)->void:
	var cache_key:=key+"/yellow_eyes"
	if not rounded_batches.has(cache_key):
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=rounded_mesh("sphere")
		mm.instance_count=2
		mm.set_instance_transform(0,Transform3D(Basis.from_scale(Vector3(0.105,0.088,0.055)),Vector3(-0.137,0.182,0.302)))
		mm.set_instance_transform(1,Transform3D(Basis.from_scale(Vector3(0.105,0.088,0.055)),Vector3(0.137,0.190,0.302)))
		rounded_batches[cache_key]=mm
	var eyes:=MultiMeshInstance3D.new()
	eyes.name="ZombieYellowEyes"
	eyes.multimesh=rounded_batches[cache_key]
	eyes.material_override=mat(g,"#ffd91f",1.45)
	eyes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	head.add_child(eyes)

static func decorate_rounded_zombie(g:Node3D,rig:Skeleton3D,kind:String)->void:
	var actor:=rig.get_parent()
	# Hide the square base rig meshes; drivers, bones and hit logic stay.
	for mount in rig.get_children():
		if mount is BoneAttachment3D:
			for child in mount.get_children():
				if child is MeshInstance3D:
					child.hide()
	var runner:=kind=="runner"
	var brute:=kind=="brute"
	var skin:="#a8bd55" if runner else "#93ad52" if brute else "#9fbf57"
	var skin_dark:="#71863d" if runner else "#667f3a" if brute else "#7b9847"
	var cloth:="#e8641e" if runner else "#71358f" if brute else "#315f9e"
	var cloth_dark:="#b94a18" if runner else "#4b2b63" if brute else "#244a7d"
	var inner:="#f3e2c7" if runner else "#5b3a73" if brute else "#ddd6c4"
	var pants:="#333947" if runner else "#3d3a4a" if brute else "#5d6242"
	var hair:="#2a211d" if runner else "#7a3428" if brute else "#20242a"
	var shoe:="#28232b" if runner else "#33262d" if brute else "#3a2d28"
	var accent:="#f4c542" if runner else "#d9a441" if brute else "#d8c9a3"
	var w:=1.18 if brute else 0.88 if runner else 0.92
	var head_w:=1.10 if brute else 0.96 if runner else 1.0
	var total_parts:=0
	var head:Node3D=rig.get_node("Visual_Head")
	var face:Array=[]
	# Rounded skull, jaw, cheeks, ears and nose replace the cube head.
	rpart(face,"sphere",0,0.135,0,0.56*head_w,0.58,0.50,skin)
	rpart(face,"sphere",0,-0.025,0.055,0.43*head_w,0.34,0.42,skin)
	rpart(face,"sphere",-0.205*head_w,0.055,0.185,0.20,0.22,0.20,skin_dark)
	rpart(face,"sphere",0.205*head_w,0.065,0.185,0.20,0.22,0.20,skin)
	rpart(face,"sphere",-0.285*head_w,0.105,-0.01,0.10,0.17,0.13,skin_dark)
	rpart(face,"sphere",0.285*head_w,0.105,-0.01,0.10,0.17,0.13,skin)
	rpart(face,"sphere",0,0.095,0.285,0.13,0.16,0.13,"#c2c971")
	# Dark sockets make the emissive yellow eyes read at gameplay distance.
	rpart(face,"sphere",-0.137,0.182,0.272,0.17,0.145,0.07,"#26301e")
	rpart(face,"sphere",0.137,0.190,0.272,0.17,0.145,0.07,"#26301e")
	rpart(face,"capsule",-0.14,0.275,0.285,0.055,0.20,0.055,hair,0,0,1.18)
	rpart(face,"capsule",0.14,0.283,0.285,0.055,0.20,0.055,hair,0,0,-1.18)
	# Open mouth, uneven teeth and tongue.
	rpart(face,"sphere",0.008,-0.035,0.275,0.27,0.16,0.08,"#2b1d24")
	rpart(face,"sphere",0.015,-0.085,0.305,0.15,0.055,0.045,"#8e3542")
	for tx in [-0.085,-0.028,0.032,0.09]:
		rpart(face,"capsule",tx,0.018,0.318,0.042,0.085,0.035,"#e7d9a6",0.12,0,tx*1.4)
	rpart(face,"capsule",-0.045,-0.088,0.318,0.038,0.065,0.032,"#c9c395",-0.1,0,0.12)
	rpart(face,"capsule",0.055,-0.088,0.318,0.038,0.065,0.032,"#e7d9a6",-0.1,0,-0.12)
	# Dirt, scratches and a torn cheek patch.
	rpart(face,"sphere",-0.225,0.105,0.245,0.09,0.06,0.035,"#718a44")
	rpart(face,"sphere",0.225,0.015,0.245,0.10,0.13,0.035,"#853b48")
	rpart(face,"capsule",0.19,0.12,0.275,0.025,0.13,0.025,"#9b484c",0,0,0.55)
	if runner:
		# Red work cap from the reference: dome, curved-looking brim, button.
		rpart(face,"sphere",0,0.345,-0.015,0.60,0.30,0.54,"#c92832")
		rpart(face,"sphere",0,0.405,-0.035,0.48,0.20,0.43,"#e0443e")
		rpart(face,"cylinder",0,0.292,0.285,0.46,0.045,0.34,"#a51f2b",0.10,0,0)
		rpart(face,"sphere",0,0.478,-0.03,0.09,0.055,0.09,accent)
		rpart(face,"sphere",-0.255,0.245,0.10,0.13,0.24,0.20,hair)
		rpart(face,"sphere",0.255,0.245,0.10,0.13,0.24,0.20,hair)
		rpart(face,"sphere",0,0.255,-0.235,0.46,0.25,0.16,hair)
	elif brute:
		# Long curly auburn silhouette, wider than the other two.
		for curl in [[-0.24,0.36,0.08],[-0.12,0.44,0.10],[0.02,0.465,0.06],[0.16,0.43,0.09],[0.27,0.35,0.05],[-0.30,0.22,0.08],[0.31,0.22,0.06],[-0.29,0.05,0.02],[0.30,0.04,0.0],[-0.18,0.40,-0.16],[0.10,0.42,-0.17],[0,0.28,-0.25]]:
			rpart(face,"sphere",curl[0],curl[1],curl[2],0.21,0.21,0.21,hair)
		rpart(face,"sphere",-0.20,0.43,0.16,0.16,0.15,0.15,"#9a4a32")
		rpart(face,"sphere",0.19,0.40,0.15,0.15,0.15,0.15,"#8d4030")
	else:
		# Messy dark spikes and side tufts.
		for spike in [[-0.20,0.39,0.05,-0.45],[-0.08,0.45,0.08,-0.18],[0.05,0.465,0.04,0.16],[0.18,0.41,0.07,0.42],[0.25,0.32,-0.05,0.65],[-0.26,0.31,-0.04,-0.65]]:
			rpart(face,"capsule",spike[0],spike[1],spike[2],0.13,0.30,0.15,hair,0.18,0,spike[3])
		rpart(face,"sphere",0,0.34,-0.12,0.52,0.28,0.36,hair)
		rpart(face,"sphere",-0.27,0.20,0.08,0.13,0.28,0.18,hair)
		rpart(face,"sphere",0.27,0.20,0.08,0.13,0.28,0.18,hair)
	rounded(head,kind+"/head",face)
	yellow_eyes(g,head,kind)
	total_parts+=face.size()+2
	var spine:Node3D=rig.get_node("Visual_Spine")
	var torso:Array=[]
	# Tapered, soft torso: chest, waist, hips, shoulders and belly.
	rpart(torso,"sphere",0,0.925,0,0.62*w,0.64,0.38,cloth)
	rpart(torso,"cylinder",0,0.725,0,0.52*w,0.36,0.34,cloth_dark)
	rpart(torso,"sphere",0,0.625,0,0.54*w,0.30,0.36,pants)
	rpart(torso,"sphere",-0.29*w,1.115,0.01,0.30*w,0.30,0.34,cloth)
	rpart(torso,"sphere",0.29*w,1.115,0.01,0.30*w,0.30,0.34,cloth)
	rpart(torso,"sphere",0,0.815,0.105,0.46*w,0.42,0.28,cloth)
	rpart(torso,"sphere",0,0.965,0.165,0.35*w,0.46,0.15,inner)
	rpart(torso,"sphere",-0.225*w,0.945,0.145,0.25*w,0.50,0.17,cloth)
	rpart(torso,"sphere",0.225*w,0.945,0.145,0.25*w,0.50,0.17,cloth)
	rpart(torso,"sphere",0,1.175,0.055,0.38*w,0.16,0.30,cloth_dark)
	rpart(torso,"cylinder",0,0.665,0,0.56*w,0.09,0.38,"#2d2733")
	rpart(torso,"sphere",0,0.665,0.19,0.13,0.09,0.045,accent)
	# Torn cloth reveals skin/dark patches front, side and back.
	rpart(torso,"sphere",-0.19*w,0.82,0.205,0.16,0.13,0.045,skin_dark)
	rpart(torso,"sphere",0.21*w,1.02,0.205,0.13,0.18,0.045,"#5d3438")
	rpart(torso,"sphere",0.16*w,0.78,-0.205,0.20,0.16,0.045,cloth_dark)
	rpart(torso,"sphere",-0.27*w,0.72,0.08,0.10,0.20,0.20,skin_dark)
	if runner:
		# Work-shirt placket, pocket and pale name patch (original, no logo).
		rpart(torso,"capsule",0,0.94,0.235,0.045,0.42,0.035,cloth_dark)
		rpart(torso,"sphere",-0.17,1.03,0.225,0.16,0.13,0.04,cloth_dark)
		rpart(torso,"sphere",0.17,1.06,0.225,0.15,0.07,0.04,"#f1e5cf")
		rpart(torso,"sphere",0.17,0.91,0.225,0.13,0.10,0.04,accent)
	elif brute:
		# Torn purple top with uneven hem and gold-stained patches.
		rpart(torso,"sphere",-0.18,0.70,0.19,0.20,0.18,0.05,skin)
		rpart(torso,"sphere",0.20,0.74,0.19,0.16,0.13,0.05,accent)
		rpart(torso,"capsule",0,0.99,0.235,0.05,0.34,0.035,cloth_dark,0,0,0.18)
	else:
		# Open blue jacket over a dirty pale shirt.
		rpart(torso,"capsule",-0.14,0.94,0.235,0.045,0.44,0.035,cloth_dark,0,0,-0.10)
		rpart(torso,"capsule",0.14,0.94,0.235,0.045,0.44,0.035,cloth_dark,0,0,0.10)
		rpart(torso,"sphere",0.02,0.88,0.235,0.17,0.20,0.04,"#a55548")
	rounded(spine,kind+"/spine",torso)
	total_parts+=torso.size()
	for side in ["L","R"]:
		var sign:=-1.0 if side=="L" else 1.0
		var arm:Node3D=rig.get_node("Visual_Arm_"+side)
		var upper:Array=[]
		rpart(upper,"sphere",0,-0.015,0,0.29*w,0.30,0.32*w,cloth)
		rpart(upper,"capsule",0,-0.135,0,0.24*w,0.32,0.26*w,cloth)
		rpart(upper,"sphere",0,-0.275,0.01,0.25*w,0.13,0.27*w,cloth_dark)
		if (runner and side=="R") or (not runner and side=="L"):
			rpart(upper,"sphere",sign*0.075,-0.19,0.105,0.12,0.16,0.07,skin_dark)
		rounded(arm,kind+"/arm/"+side,upper)
		total_parts+=upper.size()
		var fore:Node3D=rig.get_node("Visual_Forearm_"+side)
		var forearm:Array=[]
		rpart(forearm,"capsule",0,-0.105,0,0.19*w,0.36,0.21*w,skin)
		rpart(forearm,"sphere",0,-0.015,0.02,0.20*w,0.18,0.22*w,skin_dark)
		rpart(forearm,"sphere",sign*0.055,-0.17,0.075,0.09,0.13,0.06,"#718a44")
		rounded(fore,kind+"/forearm/"+side,forearm)
		total_parts+=forearm.size()
		var hand:Node3D=rig.get_node("Visual_Hand_"+side)
		var palm:Array=[]
		rpart(palm,"sphere",0,-0.075,0.025,0.23*w,0.21,0.23,skin)
		for fx in [-0.07,0.0,0.07]:
			rpart(palm,"capsule",fx*w,-0.175,0.105,0.055,0.21,0.055,skin,1.02,0,fx*2.2)
		rpart(palm,"capsule",sign*0.115*w,-0.115,0.085,0.055,0.17,0.055,skin_dark,0.82,0,sign*-0.55)
		rounded(hand,kind+"/hand/"+side,palm)
		total_parts+=palm.size()
		var leg:Node3D=rig.get_node("Visual_Leg_"+side)
		var thigh:Array=[]
		rpart(thigh,"capsule",0,-0.155,0,0.28*w,0.40,0.30*w,pants)
		rpart(thigh,"sphere",0,-0.025,0.02,0.29*w,0.25,0.31*w,pants)
		if side=="R":
			rpart(thigh,"sphere",0.055,-0.22,0.135,0.13,0.16,0.055,skin_dark)
		rounded(leg,kind+"/leg/"+side,thigh)
		total_parts+=thigh.size()
		var shin:Node3D=rig.get_node("Visual_Shin_"+side)
		var lower:Array=[]
		var torn_knee:bool=(runner and side=="R") or (brute) or (not runner and not brute and side=="L")
		rpart(lower,"sphere",0,-0.015,0.075,0.23*w,0.21,0.22,skin if torn_knee else pants)
		rpart(lower,"capsule",0,-0.145,0,0.23*w,0.36,0.25*w,pants)
		rpart(lower,"sphere",0,-0.285,0.01,0.24*w,0.12,0.26*w,cloth_dark)
		if torn_knee:
			rpart(lower,"sphere",0.045,-0.035,0.175,0.10,0.09,0.04,"#853b48")
		rounded(shin,kind+"/shin/"+side,lower)
		total_parts+=lower.size()
		var foot:Node3D=rig.get_node("Visual_Foot_"+side)
		var boot:Array=[]
		rpart(boot,"sphere",0,0.018,0.065,0.28,0.18,0.43,shoe)
		rpart(boot,"sphere",0,0.035,0.235,0.25,0.15,0.20,shoe)
		rpart(boot,"sphere",0,-0.052,0.075,0.29,0.075,0.45,accent if runner else "#211d24")
		rpart(boot,"sphere",0,0.085,-0.045,0.24,0.16,0.24,shoe)
		rounded(foot,kind+"/foot/"+side,boot)
		total_parts+=boot.size()
	actor.set_meta("visual2_profile",kind)
	actor.set_meta("visual2_cloth_color",cloth)
	actor.set_meta("visual2_rounded_parts",total_parts)

## Hero builder (Angelo photo 2026-12-20, humano2 arte PRUEBA).
## Same model in match wherever apply() runs: ~7-head human proportions
## (top ~1.79 unscaled, head ~0.27), black tapered hoodie, backpack with
## orange straps, tight fade, human shoulders/arms in two-hand aim pose.
## No BoxMesh, no slabs, no giant sphere: capsule/cylinder/sphere parts
## only, batched per joint. Base rig meshes are hidden (drivers, bones,
## held items and hit logic untouched). Preset colors sigue: skin, hair,
## pants, shoes and shirt accent come from the saved lobby preset; the
## hoodie/pack/orange straps are the photo identity for every preset.
## Face parts are MeshInstance3D (not MultiMesh) so day/shop caps and
## wardrobe head styles replace only the fade batch, never the face.
## Pivot assumption (db79a51 rig): Visual_Head y=1.30, Visual_Arm y=0.92,
## front=-Z, back=+Z. If a seat moves those pivots, retune offsets here.
static func hero_hex(c:Color)->String:
	return "#"+c.to_html(false)

static func hero_node(g:Node3D,joint:Node3D,shape:String,pos:Vector3,size:Vector3,hex:String,rot:=Vector3.ZERO)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.name="HeroFace_"+shape
	node.mesh=rounded_mesh(shape)
	node.position=pos
	node.scale=size
	node.rotation=rot
	node.material_override=mat(g,hex)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	joint.add_child(node)
	return node

static func decorate_hero(g:Node3D,rig:Skeleton3D)->void:
	var actor:=rig.get_parent()
	# Hide the chibi/blue base meshes; keep held items and drivers.
	for mount in rig.get_children():
		if mount is BoneAttachment3D:
			for child in mount.get_children():
				if child is MeshInstance3D and not child.has_meta("held_item"):
					child.hide()
	# Preset colors sigue (lobby look saved by host-validated IDs).
	var character:=String(actor.get_meta("look_character","hero_a"))
	var preset:=int(actor.get_meta("look_preset",0))
	var data:Array=preload("res://coop/character_presets.gd").preset_data(character,preset)
	var accent:String=data[1]
	var pants:String=data[2]
	var shoes:String=data[3]
	var hair:String=data[4]
	var skin:String=data[5]
	if not actor.has_meta("look_character"):
		# No saved look: photo defaults, not the blue clerk shirt.
		pants="#23262b"; shoes="#1c1e22"; hair="#14100c"; skin="#c98a5e"
	var skin_dark:=hero_hex(Color(skin).darkened(0.18))
	var skin_light:=hero_hex(Color(skin).lightened(0.10))
	var hair_light:=hero_hex(Color(hair).lightened(0.28))
	var hair_mid:=hero_hex(Color(hair).lerp(Color(skin),0.30))
	var fade_low:=hero_hex(Color(hair).lerp(Color(skin),0.58))
	var pants_dark:=hero_hex(Color(pants).darkened(0.25))
	var shoes_dark:=hero_hex(Color(shoes).darkened(0.30))
	var hoodie:="#17191d"
	var hoodie_light:="#23262c"
	var hoodie_dark:="#0f1114"
	var pack:="#202329"
	var pack_light:="#2c3038"
	var orange:="#e8641e"
	var key:="hero2/"+character+"/"+str(preset)+("" if actor.has_meta("look_character") else "/default")
	var total:=0
	# --- Head/face: small human skull, jaw, chin, ears, nose, eyes ---
	var head:Node3D=rig.get_node("Visual_Head")
	var face:Array=[
		["sphere",Vector3(0,0.335,0),Vector3(0.19,0.23,0.21),skin,Vector3.ZERO],
		["sphere",Vector3(0,0.27,-0.012),Vector3(0.16,0.14,0.18),skin,Vector3.ZERO],
		["sphere",Vector3(0,0.205,-0.035),Vector3(0.11,0.075,0.12),skin,Vector3.ZERO],
		["sphere",Vector3(-0.062,0.275,-0.07),Vector3(0.075,0.085,0.075),skin_light,Vector3.ZERO],
		["sphere",Vector3(0.062,0.275,-0.07),Vector3(0.075,0.085,0.075),skin_light,Vector3.ZERO],
		["sphere",Vector3(-0.098,0.315,0.005),Vector3(0.035,0.075,0.055),skin_dark,Vector3.ZERO],
		["sphere",Vector3(0.098,0.315,0.005),Vector3(0.035,0.075,0.055),skin_dark,Vector3.ZERO],
		["capsule",Vector3(0,0.30,-0.105),Vector3(0.04,0.075,0.045),skin_dark,Vector3(0.25,0,0)],
		["sphere",Vector3(-0.043,0.345,-0.098),Vector3(0.042,0.028,0.025),"#f6f2ea",Vector3.ZERO],
		["sphere",Vector3(0.043,0.345,-0.098),Vector3(0.042,0.028,0.025),"#f6f2ea",Vector3.ZERO],
		["sphere",Vector3(-0.043,0.345,-0.112),Vector3(0.02,0.024,0.015),"#191b1f",Vector3.ZERO],
		["sphere",Vector3(0.043,0.345,-0.112),Vector3(0.02,0.024,0.015),"#191b1f",Vector3.ZERO],
		["capsule",Vector3(-0.045,0.378,-0.10),Vector3(0.055,0.016,0.02),hair,Vector3(0,0,1.45)],
		["capsule",Vector3(0.045,0.378,-0.10),Vector3(0.055,0.016,0.02),hair,Vector3(0,0,1.69)],
		["capsule",Vector3(0,0.235,-0.095),Vector3(0.055,0.016,0.02),"#7a4438",Vector3(0,0,1.57)],
	]
	for item in face:
		hero_node(g,head,item[0],item[1],item[2],item[3],item[4])
	total+=face.size()
	# --- Fade: tight textured top, gradient sides/back, no big sphere ---
	var fade:Array=[]
	rpart(fade,"sphere",0,0.43,0.015,0.205,0.115,0.225,hair)
	rpart(fade,"sphere",0,0.42,-0.055,0.19,0.10,0.14,hair)
	for i in range(7):
		var fx:=-0.075+float(i)*0.025
		rpart(fade,"capsule",fx,0.478,-0.01+absf(fx)*0.25,0.034,0.15,0.04,hair_light if i%2==0 else hair,1.25,0,fx*1.6)
	rpart(fade,"capsule",0,0.398,-0.092,0.17,0.034,0.034,hair,0,0,1.57)
	for s in [-1.0,1.0]:
		rpart(fade,"sphere",s*0.098,0.395,0.01,0.03,0.09,0.19,hair)
		rpart(fade,"sphere",s*0.096,0.34,0.01,0.026,0.08,0.175,hair_mid)
		rpart(fade,"sphere",s*0.094,0.29,0.01,0.022,0.07,0.155,fade_low)
		rpart(fade,"capsule",s*0.095,0.265,-0.07,0.025,0.09,0.035,hair_mid)
	rpart(fade,"sphere",0,0.39,0.105,0.18,0.09,0.03,hair)
	rpart(fade,"sphere",0,0.335,0.10,0.17,0.08,0.026,hair_mid)
	rpart(fade,"sphere",0,0.285,0.095,0.155,0.07,0.022,fade_low)
	rpart(fade,"capsule",0,0.24,0.088,0.14,0.03,0.03,fade_low,0,0,1.57)
	rounded(head,key+"/fade",fade,"PlayerRounded_")
	total+=fade.size()
	# --- Torso: tapered hoodie, hood roll, backpack, orange straps ---
	var spine:Node3D=rig.get_node("Visual_Spine")
	var torso:Array=[]
	rpart(torso,"cylinder",0,1.45,0,0.11,0.26,0.115,skin_dark)
	for s in [-1.0,1.0]:
		rpart(torso,"capsule",s*0.13,1.39,0.01,0.24,0.11,0.20,hoodie,0,0,-s*0.38)
		rpart(torso,"sphere",s*0.225,1.355,-0.01,0.155,0.175,0.185,hoodie)
		rpart(torso,"sphere",s*0.225,1.405,-0.01,0.13,0.09,0.16,hoodie_light)
	rpart(torso,"cylinder",0,1.32,0,0.43,0.17,0.25,hoodie)
	rpart(torso,"cylinder",0,1.19,0,0.405,0.32,0.255,hoodie)
	rpart(torso,"cylinder",0,1.04,0,0.365,0.27,0.235,hoodie)
	rpart(torso,"cylinder",0,0.91,0,0.33,0.23,0.215,hoodie)
	rpart(torso,"cylinder",0,0.80,0,0.355,0.15,0.23,hoodie_dark)
	rpart(torso,"cylinder",0,0.70,0,0.345,0.19,0.23,pants)
	rpart(torso,"capsule",0,0.70,-0.117,0.025,0.13,0.02,pants_dark)
	# Hood roll arc + drape behind the neck (back is +Z).
	for i in range(5):
		var hx:=-0.14+float(i)*0.07
		rpart(torso,"capsule",hx,1.43-absf(hx)*0.35,0.145,0.085,0.13,0.09,hoodie_dark,0.35,0,hx*2.4)
	rpart(torso,"sphere",0,1.30,0.15,0.30,0.24,0.11,hoodie_dark)
	rpart(torso,"sphere",0,1.375,0.145,0.24,0.13,0.08,hoodie_light)
	# Pouch pocket, drawstrings with orange aglets.
	rpart(torso,"sphere",0,0.885,-0.105,0.24,0.15,0.07,hoodie_light)
	for s in [-1.0,1.0]:
		rpart(torso,"capsule",s*0.105,0.90,-0.125,0.03,0.11,0.03,hoodie_dark,0,0,s*0.55)
		rpart(torso,"capsule",s*0.045,1.20,-0.135,0.022,0.16,0.022,"#cfd3d8",0.08,0,s*0.10)
		rpart(torso,"sphere",s*0.052,1.115,-0.14,0.03,0.045,0.03,orange)
	# Backpack: tapered pack, flap, pocket, side pockets, handle.
	rpart(torso,"capsule",0,1.06,0.215,0.325,0.47,0.175,pack)
	rpart(torso,"sphere",0,1.27,0.21,0.29,0.16,0.16,pack)
	rpart(torso,"sphere",0,0.86,0.215,0.30,0.15,0.16,pack)
	rpart(torso,"sphere",0,1.20,0.285,0.27,0.20,0.07,pack_light)
	rpart(torso,"sphere",0,0.96,0.30,0.23,0.25,0.065,pack_light)
	rpart(torso,"capsule",0,1.06,0.335,0.20,0.025,0.025,hoodie_dark,0,0,1.57)
	rpart(torso,"sphere",0.085,1.03,0.34,0.035,0.06,0.025,orange)
	for s in [-1.0,1.0]:
		rpart(torso,"capsule",s*0.175,0.95,0.20,0.07,0.20,0.13,pack_light)
	rpart(torso,"capsule",0,1.375,0.20,0.16,0.035,0.04,pack_light,0,0,1.57)
	# Orange straps: over shoulders, down the chest, across the pack.
	for s in [-1.0,1.0]:
		rpart(torso,"capsule",s*0.16,1.37,-0.02,0.06,0.30,0.035,orange,1.35,0,0)
		rpart(torso,"capsule",s*0.125,1.13,-0.14,0.058,0.44,0.035,orange,0,0,-s*0.06)
		rpart(torso,"sphere",s*0.125,0.96,-0.15,0.07,0.06,0.04,hoodie_dark)
		rpart(torso,"capsule",s*0.085,1.02,0.315,0.05,0.38,0.03,orange)
	rpart(torso,"capsule",0,1.05,-0.145,0.20,0.035,0.03,hoodie_dark,0,0,1.57)
	rpart(torso,"sphere",0,1.05,-0.155,0.06,0.05,0.03,orange)
	rpart(torso,"capsule",0,0.90,0.32,0.24,0.045,0.03,orange,0,0,1.57)
	rpart(torso,"sphere",-0.07,1.20,0.325,0.09,0.05,0.02,orange)
	rounded(spine,key+"/torso",torso,"PlayerRounded_")
	total+=torso.size()
	# --- Arms/legs: human segments on the existing mounts ---
	for side in ["L","R"]:
		var s:=-1.0 if side=="L" else 1.0
		var arm:Node3D=rig.get_node("Visual_Arm_"+side)
		var upper:Array=[]
		rpart(upper,"sphere",-s*0.075,0.38,-0.045,0.15,0.17,0.16,hoodie)
		rpart(upper,"capsule",-s*0.085,0.32,-0.10,0.14,0.36,0.15,hoodie,0.85,0,s*0.12)
		rpart(upper,"capsule",-s*0.015,0.32,-0.10,0.03,0.30,0.03,accent,0.85,0,s*0.12)
		rpart(upper,"cylinder",-s*0.055,0.21,-0.235,0.125,0.10,0.13,hoodie_dark,0.85,0,0)
		rpart(upper,"sphere",-s*0.05,0.185,-0.27,0.115,0.115,0.115,hoodie_dark)
		rounded(arm,key+"/arm/"+side,upper,"PlayerRounded_")
		total+=upper.size()
		var fore:Node3D=rig.get_node("Visual_Forearm_"+side)
		var forearm:Array=[]
		if side=="R":
			rpart(forearm,"capsule",-0.045,0.15,-0.04,0.11,0.28,0.115,hoodie,0.55,0,0.08)
			rpart(forearm,"cylinder",-0.035,0.075,-0.075,0.10,0.08,0.105,hoodie_dark,0.55,0,0)
		else:
			# Support forearm crosses to the two-hand grip (photo pose).
			rpart(forearm,"capsule",0.14,0.13,-0.05,0.105,0.30,0.11,hoodie,0.25,0,-1.35)
			rpart(forearm,"cylinder",0.25,0.09,-0.065,0.095,0.08,0.10,hoodie_dark,0.25,0,-1.35)
		rounded(fore,key+"/forearm/"+side,forearm,"PlayerRounded_")
		total+=forearm.size()
		var hand:Node3D=rig.get_node("Visual_Hand_"+side)
		var palm:Array=[]
		var hx:=-0.03 if side=="R" else 0.27
		rpart(palm,"sphere",hx,0.085,0.08,0.095,0.11,0.13,"#1d1f24")
		for fi in range(4):
			rpart(palm,"capsule",hx-0.036+float(fi)*0.024,0.045,0.135,0.028,0.09,0.028,"#1d1f24",0.9,0,0)
		rpart(palm,"capsule",hx-s*0.055,0.09,0.12,0.03,0.085,0.03,skin_dark,0.8,0,s*0.5)
		rounded(hand,key+"/hand/"+side,palm,"PlayerRounded_")
		total+=palm.size()
		var leg:Node3D=rig.get_node("Visual_Leg_"+side)
		var thigh:Array=[]
		rpart(thigh,"sphere",0,0.03,0,0.17,0.20,0.19,pants)
		rpart(thigh,"capsule",0,-0.155,0,0.165,0.37,0.185,pants)
		rpart(thigh,"sphere",0,-0.305,-0.015,0.135,0.14,0.15,pants_dark)
		rpart(thigh,"capsule",s*0.085,-0.12,-0.03,0.025,0.16,0.025,pants_dark)
		rounded(leg,key+"/leg/"+side,thigh,"PlayerRounded_")
		total+=thigh.size()
		var shin:Node3D=rig.get_node("Visual_Shin_"+side)
		var lower:Array=[]
		rpart(lower,"capsule",0,-0.14,0.01,0.135,0.35,0.15,pants)
		rpart(lower,"sphere",0,-0.05,0.045,0.14,0.16,0.13,pants)
		rpart(lower,"cylinder",0,-0.30,0,0.11,0.09,0.12,pants_dark)
		rpart(lower,"capsule",0,-0.16,0.085,0.03,0.24,0.025,accent)
		rounded(shin,key+"/shin/"+side,lower,"PlayerRounded_")
		total+=lower.size()
		var foot:Node3D=rig.get_node_or_null("Visual_Foot_"+side)
		if foot!=null:
			var shoe:Array=[]
			rpart(shoe,"sphere",0,-0.04,-0.045,0.115,0.095,0.26,shoes)
			rpart(shoe,"sphere",0,-0.05,-0.155,0.105,0.08,0.11,shoes)
			rpart(shoe,"sphere",0,-0.082,-0.05,0.12,0.04,0.28,"#e8e4da")
			rpart(shoe,"capsule",0,-0.005,-0.08,0.12,0.03,0.04,orange,0,0,1.57)
			rpart(shoe,"cylinder",0,0.015,0.045,0.115,0.09,0.12,shoes_dark)
			rpart(shoe,"sphere",0,-0.03,0.075,0.11,0.10,0.09,shoes_dark)
			rounded(foot,key+"/foot/"+side,shoe,"PlayerRounded_")
			total+=shoe.size()
	actor.set_meta("modelos_arte_profile","player_human")
	actor.set_meta("hero2_parts",total)
	actor.set_meta("hero2_head_units",1.79/0.27)

static func decorate_zombie(g:Node3D,rig:Skeleton3D,kind:String)->void:
	var actor:=rig.get_parent()
	var boss:bool=actor.get_meta("roof_boss",false)
	if not boss:
		decorate_rounded_zombie(g,rig,kind)
		return
	var runner:=kind=="runner"
	var brute:=kind=="brute"
	var key:="roof_boss" if boss else kind
	var head:Node3D=rig.get_node("Visual_Head")
	var spine:Node3D=rig.get_node("Visual_Spine")
	var face:Array=[]
	var jaw:="#9ab34e" if runner else "#95a749" if brute else "#a7b75e"
	block(face,0,0.10,0.251,0.57,0.45,0.051,jaw)
	block(face,-0.268,0.095,-0.003,0.08,0.165,0.14,"#758e40")
	block(face,0.268,0.095,-0.003,0.08,0.18,0.13,"#9bb350")
	block(face,-0.134,0.178,0.285,0.168,0.139,0.038,"#2a3020")
	block(face,0.136,0.185,0.286,0.165,0.128,0.037,"#2a3020")
	block(face,-0.14,0.257,0.286,0.19,0.051,0.057,"#526338")
	block(face,0.137,0.264,0.286,0.174,0.051,0.057,"#617241")
	block(face,0.006,0.107,0.3,0.095,0.092,0.066,"#c2c971")
	block(face,-0.205,0.067,0.287,0.094,0.064,0.028,"#718a44")
	block(face,0.207,0.078,0.289,0.098,0.073,0.032,"#859645")
	block(face,0.01,-0.013,0.291,0.244,0.106,0.039,"#302330")
	block(face,-0.06,0.017,0.316,0.052,0.046,0.031,"#e7d9a6")
	block(face,0.037,0.015,0.316,0.049,0.041,0.031,"#c9c395")
	block(face,-0.01,-0.05,0.314,0.059,0.034,0.022,"#afa177")
	block(face,0.142,-0.016,0.297,0.084,0.043,0.036,"#853b48")
	block(face,0.167,-0.047,0.291,0.047,0.062,0.029,"#9b484c")
	block(face,-0.225,0.1,0.298,0.047,0.031,0.033,"#a18e5f")
	block(face,-0.195,0.129,0.3,0.049,0.028,0.03,"#b29369")
	if runner:
		# Purple snapback; pale strip and broad brim read at thumbnail size.
		block(face,0,0.346,-0.015,0.58,0.135,0.50,"#44365a")
		block(face,-0.019,0.408,-0.029,0.495,0.079,0.411,"#68507e")
		block(face,0,0.298,0.018,0.59,0.071,0.541,"#8e65ad")
		block(face,0.019,0.298,0.307,0.414,0.061,0.227,"#553869")
		block(face,-0.127,0.454,-0.013,0.19,0.026,0.22,"#8b6aa3")
		block(face,-0.02,0.31,0.296,0.135,0.047,0.027,"#c8a9d7")
	elif brute and not boss:
		# Warehouse cap: gray segmented shell, orange panel. Boss uses its authored yellow hardhat.
		block(face,0,0.35,0,0.62,0.153,0.547,"#35454b")
		block(face,0.008,0.429,-0.022,0.505,0.08,0.444,"#5e6d67")
		block(face,0.0,0.301,0.186,0.64,0.079,0.475,"#304048")
		block(face,0.0,0.319,0.411,0.532,0.039,0.043,"#efa34a")
		block(face,-0.141,0.426,0.205,0.185,0.105,0.062,"#b57556")
	elif not boss:
		# Square wind-swept chestnut tuft and chunky jagged sideburns.
		block(face,0,0.351,-0.015,0.6,0.155,0.516,"#4a302c")
		block(face,-0.109,0.43,0.023,0.30,0.086,0.425,"#73503b")
		block(face,-0.177,0.482,0.093,0.183,0.055,0.273,"#936746")
		block(face,0.151,0.405,-0.042,0.198,0.095,0.413,"#664432")
		block(face,-0.20,0.324,0.267,0.18,0.126,0.092,"#7f533c")
		block(face,-0.266,0.248,0.239,0.086,0.098,0.125,"#6d4634")
		block(face,0.244,0.28,0.233,0.108,0.098,0.091,"#5b3b33")
		block(face,-0.275,0.315,-0.111,0.069,0.12,0.22,"#5a4036")
	rounded_blocks(head,key+"/head",face)
	var eye:="#f4f87c" if runner else "#ffe277"
	detail(g,head,eye,[[Vector3(-0.137,0.181,0.318),Vector3(0.11,0.090,0.026)],[Vector3(0.137,0.189,0.318),Vector3(0.11,0.082,0.026)]],0.66)
	var torso:Array=[]
	var top:="#6e487b" if runner else "#625450" if boss else "#915d4c" if brute else "#c8bea1"
	var shadow:="#412d50" if runner else "#3d4447" if brute else "#9a907d"
	var accent:="#4fc4b3" if runner else "#eea744" if brute else "#a55548"
	block(torso,0,0.893,0.005,0.619,0.544,0.356,top)
	block(torso,-0.21,0.769,0.018,0.198,0.21,0.357,shadow)
	block(torso,0.189,0.674,0.007,0.193,0.062,0.362,shadow)
	block(torso,0.017,1.155,0.003,0.29,0.051,0.362,shadow)
	block(torso,-0.038,0.764,0.19,0.062,0.289,0.027,shadow)
	block(torso,0.129,0.947,-0.182,0.293,0.307,0.025,shadow)
	if runner:
		# Track jacket broken zipper and graphic back number.
		block(torso,0.003,0.917,0.191,0.047,0.427,0.027,"#cfbed4")
		block(torso,0.16,1.045,0.19,0.20,0.062,0.052,accent)
		block(torso,-0.176,0.735,0.19,0.154,0.064,0.045,accent)
		block(torso,0.0,0.977,-0.201,0.31,0.071,0.041,accent)
		block(torso,0.06,0.886,-0.202,0.083,0.16,0.043,accent)
	elif brute and not boss:
		block(torso,-0.204,0.887,0.192,0.158,0.514,0.053,"#ce703e")
		block(torso,0.208,0.887,0.192,0.156,0.516,0.052,"#ce703e")
		block(torso,0,0.868,-0.19,0.57,0.431,0.067,"#c97142")
		block(torso,-0.2,0.886,0.224,0.067,0.491,0.018,"#e1ce9d")
		block(torso,0.202,0.887,0.224,0.067,0.492,0.018,"#e1ce9d")
		block(torso,0,0.81,-0.231,0.54,0.087,0.024,"#efcc99")
	elif not boss:
		# Shredded collar, crooked tie, dark pixel stains, rear seam.
		block(torso,-0.099,1.09,0.193,0.119,0.104,0.043,"#e7d9ba")
		block(torso,0.065,1.061,0.192,0.101,0.096,0.04,"#e0d2b6")
		block(torso,0.001,1.03,0.224,0.079,0.083,0.044,"#863c4b")
		block(torso,0.037,0.913,0.214,0.082,0.177,0.036,"#9f5952")
		block(torso,0.067,0.811,0.206,0.093,0.074,0.028,accent)
		block(torso,-0.195,0.941,0.198,0.115,0.076,0.036,"#8a584f")
		block(torso,-0.164,0.898,0.197,0.071,0.074,0.031,"#9a6655")
		block(torso,0.216,0.705,0.193,0.082,0.104,0.032,"#768a43")
	rounded_blocks(spine,key+"/spine",torso)
	for side in ["L","R"]:
		var arm:Node3D=rig.get_node_or_null("Visual_Hand_"+side)
		if arm==null: arm=rig.get_node("Visual_Arm_"+side)
		var leg:Node3D=rig.get_node_or_null("Visual_Foot_"+side)
		if leg==null: leg=rig.get_node("Visual_Leg_"+side)
		var hand:Array=[]
		var shoe:Array=[]
		var sl:=0.109 if brute else 0.08
		if not boss:
			block(hand,0,0.336,0.009,0.258 if brute else 0.201,0.204 if brute else 0.188,0.285 if brute else 0.242,top)
			block(hand,0,0.276,0.123 if brute else 0.105,0.209 if brute else 0.171,0.083,0.085,accent if runner or brute else shadow)
			block(hand,sl,0.096,0.037,0.069,0.152,0.151,"#748741")
			block(hand,-sl,-0.065,0.065,0.08,0.127,0.115,"#bac363")
			if side=="L":
				block(hand,0,-0.008,0.007,0.238 if brute else 0.178,0.069,0.238 if brute else 0.197,"#565342" if brute else "#8f654f")
			rounded_blocks(arm,key+"/arm/"+side,hand)
		var rubber:="#d5d6a6" if runner else "#3b382f" if brute else "#a89d7c"
		var uppers:="#735497" if runner else "#504348" if brute else "#514737"
		block(shoe,0,0.319,0.143,0.237,0.223,0.045,shadow)
		if side=="L":
			block(shoe,-0.013,0.199,0.151,0.14,0.106,0.059,"#99aa57")
			block(shoe,0.075,0.259,0.153,0.075,0.067,0.064,rubber)
		block(shoe,0,0.021,0.061,0.274,0.126,0.364,uppers)
		block(shoe,0,-0.031,0.062,0.28,0.047,0.366,rubber)
		block(shoe,0,0.059,0.192,0.178,0.037,0.106,accent if runner else uppers)
		rounded_blocks(leg,key+"/leg/"+side,shoe)
