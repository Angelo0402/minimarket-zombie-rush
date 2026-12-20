extends Node3D
const LOCATION:=Vector3(-20.45,0.03,22.0)
const RECOVERY:=20
var game:Node3D
var used:=false

func _ready()->void:
	position=LOCATION
	var casing:Material=game.mat(Color("#efe9da"),0.65,0.13)
	var red:Material=game.mat(Color("#ed555d"),0.54,0.72)
	var dark:Material=game.mat(Color("#583548"),0.79)
	game.box(self,Vector3(0,0.25,0),Vector3(0.64,0.40,0.46),casing)
	game.box(self,Vector3(0,0.47,0),Vector3(0.29,0.07,0.11),dark)
	game.box(self,Vector3(0,0.25,0.242),Vector3(0.23,0.06,0.025),red)
	game.box(self,Vector3(0,0.25,0.245),Vector3(0.06,0.23,0.025),red)
	var sign:=Label3D.new()
	sign.text="FIRST AID +20"
	sign.font_size=38
	sign.pixel_size=0.0085
	sign.modulate=Color("#ffe6e4")
	sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	add_child(sign)
	sign.position.y=0.94

func _process(_delta:float)->void:
	if used or game.intro_playing or game.changing_map or game.resetting_run or game.health<=0 or game.health>=100:
		return
	if game.player.global_position.distance_to(global_position)>0.88:
		return
	var healed:int=mini(RECOVERY,100-int(game.health))
	used=true
	game.health+=healed
	game.announce("FIRST AID  +%d HEALTH" % healed,1.5)
	game.refresh()
	hide()
	set_process(false)
