extends Node3D
## Presentation only. Night modelos arte PRUEBA: authored parts render as rounded ellipsoids. Uses the existing seven-bone rig and leaves held items,
## the controller, health, physics and save data untouched.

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

static func v(p:Array,x:float,y:float,z:float,w:float,h:float,d:float,c:String)->void:
	# Angelo 2026-12-20: human proportions, outfit slim with body.
	FIT.block(p,x*0.74,y,z*0.85,w*0.74,h,d*0.85,c)

func configure(target:Node3D,threshold:float)->void:
	actor=target
	door_z=threshold
	var rig:=actor.get_node("CharacterSkeleton") as Skeleton3D
	var head:=rig.get_node("Visual_Head") as Node3D
	var spine:=rig.get_node("Visual_Spine") as Node3D
	var h:=group(head,"WoodlandCap")
	var a:Array=[]
	v(a,0,0.320,-0.004,0.602,0.178,0.546,CAP)
	v(a,0,0.425,-0.018,0.546,0.072,0.481,CAP)
	v(a,0,0.247,-0.008,0.612,0.049,0.553,CAP_LOW)
	v(a,0,0.256,-0.318,0.547,0.044,0.185,CAP_LOW)
	v(a,0,0.247,-0.401,0.451,0.028,0.095,DARK_CAMO)
	v(a,-0.009,0.465,-0.004,0.073,0.022,0.075,CAP_LOW)
	# Drab, stepped irregular camo patches: crown and all four visible panels.
	v(a,-0.161,0.440,0.126,0.182,0.047,0.116,MOSS)
	v(a,-0.202,0.441,0.065,0.098,0.046,0.079,OLIVE)
	v(a,0.117,0.448,-0.081,0.139,0.034,0.172,DARK_CAMO)
	v(a,0.045,0.447,-0.126,0.112,0.036,0.096,DARK_CAMO)
	v(a,0.109,0.446,0.129,0.163,0.035,0.101,BROWN)
	v(a,0.187,0.448,0.168,0.091,0.034,0.067,BROWN)
	v(a,-0.105,0.445,-0.117,0.161,0.040,0.089,OLIVE)
	v(a,-0.178,0.346,0.270,0.127,0.083,0.013,MOSS)
	v(a,-0.114,0.316,0.273,0.120,0.051,0.010,OLIVE)
	v(a,0.148,0.353,0.271,0.147,0.073,0.014,BROWN)
	v(a,0.163,0.306,0.273,0.094,0.044,0.012,DARK_CAMO)
	v(a,0.021,0.362,0.272,0.144,0.056,0.012,DARK_CAMO)
	v(a,0,0.275,0.283,0.222,0.042,0.020,CAP_LOW)
	v(a,0.083,0.275,0.296,0.071,0.041,0.014,"#757563")
	v(a,-0.303,0.347,-0.090,0.012,0.087,0.134,BROWN)
	v(a,-0.303,0.317,0.054,0.012,0.065,0.163,DARK_CAMO)
	v(a,-0.304,0.350,0.159,0.012,0.084,0.101,MOSS)
	v(a,0.304,0.359,-0.156,0.012,0.076,0.153,OLIVE)
	v(a,0.304,0.321,0.025,0.012,0.062,0.133,BROWN)
	v(a,0.304,0.373,0.134,0.012,0.063,0.146,DARK_CAMO)
	v(a,-0.132,0.357,-0.280,0.123,0.083,0.015,OLIVE)
	v(a,0.091,0.353,-0.280,0.189,0.078,0.016,DARK_CAMO)
	FIT.rounded_blocks(h,"shop_costume_cap",a,"PlayerRounded_")

	var top:=group(spine,"CharcoalPullover")
	a=[]
	v(a,0,0.911,0.028,0.697,0.571,0.425,BODY)
	v(a,0,1.116,0.021,0.750,0.187,0.414,SHOULDERS)
	v(a,0,0.647,0.032,0.646,0.113,0.403,SHADOW)
	v(a,0,0.702,0.248,0.594,0.022,0.019,SEAM)
	# Folded hood: a dark inner inset and a stepped lighter rim shape.
	v(a,0,1.164,0.253,0.441,0.246,0.207,SHADOW)
	v(a,0,1.204,0.369,0.354,0.097,0.048,SHOULDERS)
	v(a,0,1.069,0.325,0.305,0.141,0.098,SHOULDERS)
	v(a,0,1.005,0.310,0.190,0.053,0.074,SHOULDERS)
	v(a,0,1.166,0.395,0.205,0.113,0.026,SHADOW)
	v(a,-0.161,1.159,0.388,0.060,0.145,0.026,SEAM)
	v(a,0.161,1.159,0.388,0.060,0.145,0.026,SEAM)
	v(a,0,1.025,0.361,0.012,0.091,0.012,SEAM)
	# The front is modeled as well: pouch and two short drawstrings.
	v(a,0,0.783,-0.205,0.375,0.124,0.058,SHOULDERS)
	v(a,-0.109,0.824,-0.239,0.026,0.070,0.014,SEAM)
	v(a,0.109,0.824,-0.239,0.026,0.070,0.014,SEAM)
	v(a,-0.064,1.095,-0.193,0.019,0.148,0.024,"#4a4a45")
	v(a,0.064,1.088,-0.193,0.019,0.169,0.024,"#4a4a45")
	FIT.rounded_blocks(top,"shop_costume_pullover",a,"PlayerRounded_")

	for side in ["L","R"]:
		var sleeve:=group(rig.get_node("Visual_Arm_"+side),"HoodieSleeve")
		a=[]
		v(a,0,0.000,0.064,0.240,0.273,0.376,SHOULDERS)
		v(a,0,-0.016,-0.090,0.214,0.240,0.193,BODY)
		v(a,0,-0.020,-0.151,0.213,0.241,0.075,SHADOW)
		v(a,0,-0.025,-0.220,0.179,0.179,0.123,"#efaf7f")
		FIT.rounded_blocks(sleeve,"shop_costume_sleeve",a,"PlayerRounded_")
		var leg:=group(rig.get_node("Visual_Leg_"+side),"DarkWorkPants")
		a=[]
		v(a,0,-0.235,-0.008,0.274,0.481,0.321,"#232321")
		v(a,-0.134,-0.259,0.025,0.017,0.360,0.206,"#343532")
		v(a,0,-0.462,-0.033,0.283,0.048,0.341,"#181b1c")
		v(a,0,-0.516,-0.057,0.286,0.134,0.377,"#1b1c1a")
		v(a,0,-0.575,-0.062,0.289,0.041,0.383,"#3c3a34")
		FIT.rounded_blocks(leg,"shop_costume_work_pants",a,"PlayerRounded_")

	glasses=group(head,"TryOnSunglasses",true)
	a=[]
	for side in [-1.0,1.0]:
		v(a,side*0.142,0.172,-0.290,0.225,0.128,0.043,"#141518")
		v(a,side*0.142,0.172,-0.317,0.177,0.085,0.014,"#32465a")
		v(a,side*0.136,0.195,-0.326,0.133,0.015,0.012,"#738999")
		v(a,side*0.275,0.179,-0.164,0.036,0.049,0.255,"#17171b")
	v(a,0,0.179,-0.310,0.126,0.035,0.033,"#121316")
	FIT.rounded_blocks(glasses,"shop_costume_sunglasses",a,"PlayerRounded_")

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
