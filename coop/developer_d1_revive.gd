extends RefCounted
## Fictional held D1 revival rules. Called only by the host rehearsal clock.
const Cover:=preload("res://levels/enemy_cover_navigation.gd")
const Market:=preload("res://levels/market_block_expansion.gd")
const West:=preload("res://levels/west_service_lane.gd")
const HOLD_SECONDS:=5
const BLEED_SECONDS:=60
const RESTORED_HP:=50
const CRAWL_SPEED:=1.05
const REACH:=1.45

static func valid_pair(game:Node3D,source:Vector3,target:Vector3)->bool:
	return source.distance_to(target)<=REACH and Cover.sight_clear(game,source,target) and not West.blocked(source,target) and not Market.crosses(source,target,0.0,true)

static func advance(game:Node3D,previous:Dictionary,poses:Dictionary,health:Dictionary,inputs:Dictionary,now_msec:int,hz:int)->Dictionary:
	var rescuer:=0
	var target:=0
	for id:int in poses:
		var current:Dictionary=health.get(id,{})
		var intent:Dictionary=inputs.get(id,{})
		if int(current.get("hp",0))<=0 or not bool(intent.get("revive",false)) or int(intent.get("expires",0))<now_msec:
			continue
		for other:int in poses:
			if other==id:
				continue
			var other_state:Dictionary=health.get(other,{})
			if bool(other_state.get("down",false)) and not bool(other_state.get("eliminated",false)) and valid_pair(game,poses[id].position,poses[other].position):
				rescuer=id
				target=other
				break
		if rescuer!=0:
			break
	if rescuer==0:
		return {}
	var steps:=1
	if int(previous.get("rescuer",0))==rescuer and int(previous.get("target",0))==target:
		steps=int(previous.get("steps",0))+1
	var total:=HOLD_SECONDS*hz
	return {"rescuer":rescuer,"target":target,"steps":mini(steps,total),"fraction":minf(1.0,float(steps)/float(total)),"complete":steps>=total}
