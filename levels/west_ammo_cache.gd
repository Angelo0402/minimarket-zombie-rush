extends Node3D

const LOCATION:=Vector3(-21.38,0.025,30.0)
const PICKUP_DISTANCE:=0.94
var game:Node
var used:=false

func _ready()->void:
	position=LOCATION
	var body:Material=game.mat(Color("#313d48"),0.71,0.08)
	var lip:Material=game.mat(Color("#bb8541"),0.56,0.36)
	var ink:Material=game.mat(Color("#ffe6a3"),0.65,0.28)
	var steel:Material=game.mat(Color("#8b9699"),0.57,0.12)
	game.box(self,Vector3(0,0.21,0),Vector3(0.83,0.36,0.55),body)
	game.box(self,Vector3(0,0.43,0),Vector3(0.89,0.12,0.58),lip)
	for x in [-0.27,0.27]:
		game.box(self,Vector3(x,0.23,-0.286),Vector3(0.081,0.29,0.024),steel)
	game.box(self,Vector3(0,0.25,-0.294),Vector3(0.34,0.145,0.025),ink)
	game.box(self,Vector3(0,0.50,0),Vector3(0.26,0.07,0.11),steel)
	var plaque:=Label3D.new()
	plaque.text="AMMO CACHE"
	plaque.font_size=40
	plaque.pixel_size=0.0095
	plaque.modulate=Color("#ffe6a3")
	plaque.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	add_child(plaque)
	plaque.position.y=0.99

func _process(_delta:float)->void:
	if used or game.intro_playing or game.changing_map or game.resetting_run or game.health<=0:
		return
	var here:Vector3=game.player.global_position
	if here.distance_to(global_position)>PICKUP_DISTANCE:
		return
	# The regular ammo pickup also refuses a full loadout and only fills owned gear.
	if not game.refill_owned_ammo():
		return
	used=true
	game.coin_sound.play()
	game.announce("AMMO CACHE  •  WEAPONS REFILLED",2.15)
	game.refresh()
	hide()
	set_process(false)
