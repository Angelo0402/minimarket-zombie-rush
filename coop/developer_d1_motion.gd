extends RefCounted
## Host-only motion for the opt-in held D1 rehearsal. No inputs are ever
## forwarded to the authored campaign's own process or combat.
const Cover=preload("res://levels/enemy_cover_navigation.gd")
const SPEED:=3.75
const MAX_STEP:=0.095
const IDLE_MSEC:=280
const SNAP_SECONDS:=0.05

static func step(game:Node3D,origin:Vector3,intent:Vector2,yaw:float,dt:float,pace:=SPEED)->Vector3:
	var world:=Basis(Vector3.UP,yaw)*Vector3(intent.x,0,intent.y)
	var amount:=world.length()*clampf(pace,0.0,SPEED)*clampf(dt,0.0,0.05)
	var heading:=world.normalized()
	var pos:=origin
	while amount>0.00001:
		var distance:=minf(amount,MAX_STEP)
		amount-=distance
		var target:=pos+heading*distance
		var next:Vector3=game.constrain_move(pos,target)
		if next.distance_to(pos)>distance+0.003:
			break
		if Cover.first_solid(game,pos,next).has_volume():
			var slide_x:Vector3=game.constrain_move(pos,Vector3(target.x,0,pos.z))
			var slide_z:Vector3=game.constrain_move(pos,Vector3(pos.x,0,target.z))
			var x_ok:bool=slide_x.distance_to(pos)<=distance+0.003 and not Cover.first_solid(game,pos,slide_x).has_volume()
			var z_ok:bool=slide_z.distance_to(pos)<=distance+0.003 and not Cover.first_solid(game,pos,slide_z).has_volume()
			if x_ok and z_ok:
				next=slide_x if slide_x.distance_squared_to(pos)>slide_z.distance_squared_to(pos) else slide_z
			elif x_ok:
				next=slide_x
			elif z_ok:
				next=slide_z
			else:
				break
		if next.distance_squared_to(pos)<0.0000001:
			break
		pos=Vector3(next.x,0.0,next.z)
	return pos
