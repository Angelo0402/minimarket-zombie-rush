extends Node3D
## Continuous exterior set: retain the original train cars, warning marks,
## cold-chain signs and snow banks. No new world, environment or round.
const Depot:=preload("res://levels/frozen_depot.gd")
const ORIGIN:=Vector3(0,0,190)
static var _cover:Array[AABB]=[]
var _capture:=false
var _host:Node3D
var _lamps:Array[OmniLight3D]=[]
var _power:Array[float]=[]

static func solids()->Array[AABB]:
	if _cover.is_empty():
		# Use the exact same source dimensions as build, even if navigation is
		# requested before the map exists. Detached art helper nodes are freed.
		var probe=new()
		probe._capture=true
		Depot.build(probe)
		probe.free()
	return _cover.duplicate()

static func build(g:Node3D)->Node3D:
	if g.has_node("OpenWorldFrozenDepot"):return g.get_node("OpenWorldFrozenDepot")
	var sector=new()
	sector.name="OpenWorldFrozenDepot"
	sector.position=ORIGIN
	sector.rotation.y=PI
	sector._host=g
	g.add_child(sector)
	Depot.build(sector)
	return sector

func mat(c:Color,rough:=.68,glow:=.0,metal:=.0)->StandardMaterial3D:
	return null if _capture else _host.mat(c,rough,glow,metal)

func box(parent:Node3D,at:Vector3,size:Vector3,material:Material)->MeshInstance3D:
	if _capture:
		if parent==self and size.y>=.12 and at.y>0.:
			var world_center:=ORIGIN+Vector3(-at.x,at.y,-at.z)
			_cover.append(AABB(world_center-size*.5,size))
		return null
	return _host.box(parent,at,size,material)

func lamp(at:Vector3,tint:Color,energy:float,reach:float)->OmniLight3D:
	if _capture:return null
	var l:=OmniLight3D.new()
	l.position=at
	l.light_color=tint
	l.light_energy=0.
	l.visible=false
	l.omni_range=reach
	l.shadow_enabled=false
	add_child(l)
	_lamps.append(l)
	_power.append(energy)
	return l

func block_sign(words:String,at:Vector3,tint:Color,pixel_scale:=.008)->void:
	if _capture:return
	var label:=Label3D.new()
	label.text=words
	label.position=at
	label.font_size=48
	label.pixel_size=minf(pixel_scale,.0055)
	label.modulate=tint
	add_child(label)

func _process(_dt:float)->void:
	if _capture or not is_instance_valid(_host.player):return
	if _host.player.global_position.distance_squared_to(global_position)>70.0*70.0:
		for lamp in _lamps:
			if lamp.visible:
				lamp.visible=false
				lamp.light_energy=0.0
		return
	var p:=to_local(_host.player.global_position)
	for i in _lamps.size():
		var l:=_lamps[i]
		var fade:=1.-smoothstep(12.,21.,p.distance_to(l.position))
		l.light_energy=_power[i]*fade
		l.visible=fade>.001
