extends Node3D
## Presentation only. Humano2 arte PRUEBA: same ~7-head hero body as
## reference_character_art (tapered charcoal hoodie, backpack + orange
## straps, human shoulders/arms), woodland cap and sunglasses sized to
## the human head. Capsule/cylinder/sphere parts only, no slabs.
## Uses the existing rig and leaves held items, the controller, health,
## physics and save data untouched.

const FIT=preload("res://levels/reference_character_art.gd")
const META:=&"shop_reference_sunglasses"
const BODY:="#191b1d"
const SHOULDERS:="#232629"
const SEAM:="#323637"
const SHADOW:="#111416"
const CAP:="#393e29"
const CAP_LOW:="#262b1e"
const OLIVE:="#576146"
const MOSS:="#797a52"
const DARK_CAMO:="#282c28"
const BROWN:="#5b4e37"
const PACK:="#202329"
const PACK_LIGHT:="#2c3038"
const ORANGE:="#e8641e"
var actor:Node3D
var door_z:=9.03
var changed: Array[Node3D]=[]
var pieces: Array[Node3D]=[]
var glasses: Node3D
var indoors:=false

static func install(g:Node3D,target:Node3D)->Node3D:
	var fit:Node3D=load("res://levels/shop_reference_outfit.gd").new()
	fit.name="ShopReferenceOutfit"
	fit.process_priority=90
	target.add_child(fit)
	fit.configure(target,float(g.DOOR_Z))
	return fit

static func set_sunglasses(target:Node3D,enabled:bool)->void:
	target.set_meta(META,enabled)

static func has_sunglasses(target:Node3D)->bool:
	return bool(target.get_meta(META,false))

func group(mount:Node3D,piece:String,overlay_only:=false)->Node3D:
	if not overlay_only:
		for n in mount.get_children():
			if n is GeometryInstance3D and n.visible and not n.has_meta("held_item"):
				if mount.name=="Visual_Head" and not (n is MultiMeshInstance3D):
					continue # Skin, eyes and expression stay intact.
				changed.append(n)
	var node:=Node3D.new()
	node.name=piece
	node.hide()
	mount.add_child(node)
	if not overlay_only:
		pieces.append(node)
	return node

static func r(p:Array,shape:String,x:float,y:float,z:float,w:float,h:float,d:float,c:String,rx:=0.0,ry:=0.0,rz:=0.0)->void:
	# Authored at true human size (hero2 proportions); no slim-factor hack.
	FIT.rpart(p,shape,x,y,z,w,h,d,c,rx,ry,rz)

func configure(target:Node3D,threshold:float)->void:
	actor=target
	door_z=threshold
	var rig:=actor.get_node("CharacterSkeleton") as Skeleton3D
	var head:=rig.get_node("Visual_Head") as Node3D
	var spine:=rig.get_node("Visual_Spine") as Node3D
	var h:=group(head,"WoodlandCap")
	var a:Array=[]
	# Cap dome/brim sized to the human head (skull 0.19 wide, top y~0.45).
	r(a,"sphere",0,0.445,0.01,0.235,0.13,0.25,CAP)
	r(a,"sphere",0,0.475,0.0,0.20,0.08,0.215,CAP)
	r(a,"cylinder",0,0.40,0.005,0.24,0.045,0.255,CAP_LOW)
	r(a,"sphere",0,0.395,-0.155,0.21,0.028,0.13,CAP_LOW)
	r(a,"sphere",0,0.388,-0.20,0.17,0.018,0.06,DARK_CAMO)
	r(a,"sphere",0,0.51,0.0,0.04,0.025,0.04,CAP_LOW)
	# Drab camo patches on crown and panels, scaled to the smaller dome.
	r(a,"sphere",-0.06,0.50,0.05,0.08,0.03,0.06,MOSS)
	r(a,"sphere",0.055,0.505,-0.04,0.07,0.028,0.075,DARK_CAMO)
	r(a,"sphere",0.045,0.50,0.06,0.065,0.026,0.055,BROWN)
	r(a,"sphere",-0.05,0.505,-0.055,0.06,0.026,0.05,OLIVE)
	r(a,"sphere",-0.07,0.44,0.115,0.06,0.05,0.02,MOSS)
	r(a,"sphere",0.065,0.445,0.115,0.065,0.045,0.02,BROWN)
	r(a,"sphere",-0.115,0.44,-0.02,0.02,0.06,0.08,BROWN)
	r(a,"sphere",0.115,0.445,0.03,0.02,0.055,0.07,OLIVE)
	r(a,"sphere",-0.055,0.45,-0.115,0.06,0.04,0.02,OLIVE)
	r(a,"sphere",0.05,0.455,-0.115,0.075,0.035,0.02,DARK_CAMO)
	FIT.rounded(h,"shop_hero2_costume_cap",a,"PlayerRounded_")

	var top:=group(spine,"CharcoalPullover")
	a=[]
	# Same tapered torso as the hero builder: neck, traps, deltoids,
	# chest -> waist -> hem, hood roll, pouch, backpack, orange straps.
	r(a,"cylinder",0,1.45,0,0.11,0.26,0.115,"#c98a5e")
	for s in [-1.0,1.0]:
		r(a,"capsule",s*0.13,1.39,0.01,0.24,0.11,0.20,BODY,0,0,-s*0.38)
		r(a,"sphere",s*0.225,1.355,-0.01,0.155,0.175,0.185,SHOULDERS)
		r(a,"sphere",s*0.225,1.405,-0.01,0.13,0.09,0.16,SHOULDERS)
	r(a,"cylinder",0,1.32,0,0.43,0.17,0.25,BODY)
	r(a,"cylinder",0,1.19,0,0.405,0.32,0.255,BODY)
	r(a,"cylinder",0,1.04,0,0.365,0.27,0.235,BODY)
	r(a,"cylinder",0,0.91,0,0.33,0.23,0.215,BODY)
	r(a,"cylinder",0,0.80,0,0.355,0.15,0.23,SHADOW)
	r(a,"cylinder",0,0.70,0,0.345,0.19,0.23,"#232321")
	for i in range(5):
		var hx:=-0.14+float(i)*0.07
		r(a,"capsule",hx,1.43-absf(hx)*0.35,0.145,0.085,0.13,0.09,SHADOW,0.35,0,hx*2.4)
	r(a,"sphere",0,1.30,0.15,0.30,0.24,0.11,SHADOW)
	r(a,"sphere",0,1.375,0.145,0.24,0.13,0.08,SHOULDERS)
	r(a,"sphere",0,0.885,-0.105,0.24,0.15,0.07,SHOULDERS)
	for s in [-1.0,1.0]:
		r(a,"capsule",s*0.105,0.90,-0.125,0.03,0.11,0.03,SHADOW,0,0,s*0.55)
		r(a,"capsule",s*0.045,1.20,-0.135,0.022,0.16,0.022,"#4a4a45",0.08,0,s*0.10)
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
	FIT.rounded(top,"shop_hero2_costume_pullover",a,"PlayerRounded_")

	for side in ["L","R"]:
		var s:=-1.0 if side=="L" else 1.0
		var sleeve:=group(rig.get_node("Visual_Arm_"+side),"HoodieSleeve")
		a=[]
		# Human upper-arm sleeve on the aim pose, same offsets as hero.
		r(a,"sphere",-s*0.075,0.38,-0.045,0.15,0.17,0.16,SHOULDERS)
		r(a,"capsule",-s*0.085,0.32,-0.10,0.14,0.36,0.15,BODY,0.85,0,s*0.12)
		r(a,"cylinder",-s*0.055,0.21,-0.235,0.125,0.10,0.13,SHADOW,0.85,0,0)
		r(a,"sphere",-s*0.05,0.185,-0.27,0.115,0.115,0.115,SHADOW)
		FIT.rounded(sleeve,"shop_hero2_costume_sleeve_"+side,a,"PlayerRounded_")
		var leg:=group(rig.get_node("Visual_Leg_"+side),"DarkWorkPants")
		a=[]
		# Tapered thigh only; hero shin/shoe stay (no full-length slab).
		r(a,"sphere",0,0.03,0,0.17,0.20,0.19,"#232321")
		r(a,"capsule",0,-0.155,0,0.165,0.37,0.185,"#232321")
		r(a,"capsule",s*0.085,-0.14,0.01,0.02,0.22,0.10,SEAM)
		r(a,"sphere",0,-0.305,-0.015,0.135,0.14,0.15,SHADOW)
		FIT.rounded(leg,"shop_hero2_costume_work_pants_"+side,a,"PlayerRounded_")

	glasses=group(head,"TryOnSunglasses",true)
	a=[]
	# Lenses/temples sized to the human face (eyes local y~0.345).
	for side in [-1.0,1.0]:
		r(a,"sphere",side*0.05,0.345,-0.105,0.085,0.06,0.03,"#141518")
		r(a,"sphere",side*0.05,0.345,-0.12,0.065,0.04,0.015,"#32465a")
		r(a,"capsule",side*0.05,0.362,-0.125,0.05,0.012,0.012,"#738999",0,0,1.57)
		r(a,"capsule",side*0.098,0.35,-0.02,0.018,0.16,0.018,"#17171b",1.57,0,0)
	r(a,"capsule",0,0.35,-0.11,0.035,0.016,0.016,"#121316",0,0,1.57)
	FIT.rounded(glasses,"shop_hero2_costume_sunglasses",a,"PlayerRounded_")

func _process(_dt:float)->void:
	refresh_visuals()

func refresh_visuals(force:=false)->void:
	var manual:=bool(actor.get_meta("wardrobe_manual",false))
	# Same door definition as original game. Small hysteresis keeps the costume
	# stable when a stopped player is precisely at the threshold.
	var here:=actor.position
	var next:=not manual and absf(here.x)<7.05 and here.z>-9.1 and here.z<door_z+(0.13 if indoors else -0.13)
	if next!=indoors or (force and next):
		indoors=next
		for n in changed:
			n.visible=not indoors
		for n in pieces:
			n.visible=indoors
	var wear:=indoors and has_sunglasses(actor)
	if glasses.visible!=wear:
		glasses.visible=wear
