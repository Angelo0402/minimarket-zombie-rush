extends Node3D

const TAG_POINT:=Vector3(-21.15,0.01,26.72)
const RETURN_POINT:=Vector3(-9.45,0.01,14.90)
const REWARD:=12
const PICKUP_RANGE:=0.90
enum Phase { LOST, CARRYING, RETURNED }
var game:Node
var phase:=Phase.LOST
var tag_marker:Node3D
var drop_box:Node3D
var return_label:Label3D
var advertised:=false

func _ready()->void:
	var zinc:Material=game.mat(Color("#3f5261"),0.74,0.10)
	var ink:Material=game.mat(Color("#ffd98f"),0.64,0.44)
	var green:Material=game.mat(Color("#87d2ab"),0.57,0.31)
	var dark:Material=game.mat(Color("#333649"),0.65,0.10)
	tag_marker=Node3D.new()
	tag_marker.name="TagPickup"
	add_child(tag_marker)
	tag_marker.position=TAG_POINT
	# Flat painted corner marks. The tag is a chamfered pixel/voxel inventory marker.
	for side in [-1.0,1.0]:
		game.box(tag_marker,Vector3(side*0.37,0.021,0.32),Vector3(0.06,0.016,0.19),green)
		game.box(tag_marker,Vector3(side*0.31,0.021,0.41),Vector3(0.18,0.016,0.05),green)
	game.box(tag_marker,Vector3(0,0.23,0),Vector3(0.28,0.46,0.087),zinc)
	game.box(tag_marker,Vector3(0,0.22,0.054),Vector3(0.218,0.35,0.022),ink)
	game.box(tag_marker,Vector3(0,0.39,0.067),Vector3(0.077,0.064,0.020),dark)
	for stripe in [-0.061,0.0,0.061]:
		game.box(tag_marker,Vector3(stripe,0.19,0.067),Vector3(0.026,0.11,0.018),dark)
	plaque(tag_marker,"LOST SUPPLY TAG",Color("#ffde9b"),0.90)
	drop_box=Node3D.new()
	drop_box.name="TagReturn"
	add_child(drop_box)
	drop_box.position=RETURN_POINT
	game.box(drop_box,Vector3(0,0.08,0),Vector3(0.63,0.11,0.47),zinc)
	game.box(drop_box,Vector3(0,0.25,0),Vector3(0.55,0.34,0.43),dark)
	game.box(drop_box,Vector3(0,0.44,0.01),Vector3(0.59,0.09,0.45),green)
	game.box(drop_box,Vector3(0,0.34,0.233),Vector3(0.19,0.047,0.019),ink)
	return_label=plaque(drop_box,"SUPPLY RETURN +12",Color("#bfe8c5"),1.03)

func plaque(parent:Node3D,message:String,color:Color,y:float)->Label3D:
	var label:=Label3D.new()
	label.text=message
	label.font_size=38
	label.pixel_size=0.0086
	label.modulate=color
	label.outline_size=8
	label.outline_modulate=Color("#182337")
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(label)
	label.position=Vector3(0,y,0)
	return label

func carrying()->bool:
	return phase==Phase.CARRYING

func _process(_delta:float)->void:
	if phase==Phase.RETURNED or game.intro_playing or game.changing_map or game.resetting_run or game.health<=0:
		return
	var point:Vector3=game.player.global_position
	if phase==Phase.LOST:
		if point.distance_to(tag_marker.global_position)<=PICKUP_RANGE:
			phase=Phase.CARRYING
			tag_marker.hide()
			return_label.text="RETURN TAG +12"
			game.announce("TAG FOUND  •  RETURN TO THE STREET SHOP",2.35)
		elif not advertised and point.distance_to(drop_box.global_position)<1.89:
			advertised=true
			game.announce("OPTIONAL  •  FIND THE TAG IN THE WEST LANE",2.35)
	elif point.distance_to(drop_box.global_position)<=PICKUP_RANGE:
		phase=Phase.RETURNED
		game.earn_money(REWARD,"lost_tag:returned")
		game.coin_sound.play()
		game.announce("TAG RETURNED  •  +%d COINS" % REWARD,2.35)
		return_label.text="TAG RETURNED"
		return_label.modulate=Color("#a4b7ae")
		game.refresh()
		set_process(false)
