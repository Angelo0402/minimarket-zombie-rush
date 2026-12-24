extends Node3D
## Chunk streamer: nearby chunks keep authored LOD meshes; far chunks keep HLOD only.

var game:Node3D
var chunks:Array[Dictionary]=[]
const DETAIL_RADIUS:=118.0
const HLOD_RADIUS:=430.0

func configure(g:Node3D, built:Array[Dictionary])->void:
	game=g
	chunks=built
	name="OpenWorldStream"
	set_process(true)

func _process(_dt:float)->void:
	if not is_instance_valid(game) or not is_instance_valid(game.player):
		return
	var p:Vector3=game.player.position
	var view:=game.get_viewport()
	if view!=null and is_instance_valid(view.get_camera_3d()):
		p=view.get_camera_3d().global_position
	elif is_instance_valid(game.camera):
		p=game.camera.global_position
	for chunk:Dictionary in chunks:
		var dx:float=p.x-float(chunk.cx)
		var dz:float=p.z-float(chunk.cz)
		var dist:=sqrt(dx*dx+dz*dz)
		var detail:Node3D=chunk.detail
		var hlod:Node3D=chunk.hlod
		if is_instance_valid(detail):
			detail.visible=dist<DETAIL_RADIUS
		if is_instance_valid(hlod):
			hlod.visible=dist>=90.0 and dist<HLOD_RADIUS
