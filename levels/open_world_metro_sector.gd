extends Node3D
## Adapter for the original District 7 set. No street collision registry, lighting
## controller, wave director or scene transition is installed by this sector.
const Metro:=preload("res://levels/metro_station.gd")
const ORIGIN:=Vector3(122.5,0,78)
const ENTRY:=ORIGIN+Vector3(0,0,17.8)
const WALK_X:=6.2
const WALK_NEAR:=-7.05
const WALK_FAR:=19.4
static var _cover:Array[AABB]=[]
var _host:Node3D


static func build(g:Node3D)->Node3D:
	if g.has_node("OpenWorldMetroSector"):
		return g.get_node("OpenWorldMetroSector")
	var sector=new()
	sector.name="OpenWorldMetroSector"
	sector.position=ORIGIN
	sector._host=g
	sector.visible=false
	g.add_child(sector)
	# The legacy station tweaks its environment. A detached temporary resource
	# accepts those values, never registering a WorldEnvironment with the game.
	var local_world:=WorldEnvironment.new()
	local_world.environment=Environment.new()
	_cover.clear()
	Metro.build(sector,local_world)
	local_world.free()
	sector._return_bulkhead()
	sector.visibility_changed.connect(sector._sync_activity)
	sector._sync_activity()
	return sector

func _return_bulkhead()->void:
	# Outer service bulkhead closes the original set's open campaign entrance.
	# Its plated hatch is the visible target for the shared portal interaction.
	var concrete:=mat(Color("#42796b"),.72)
	var metal:=mat(Color("#758981"),.54,0.,.28)
	var steel:=mat(Color("#263631"),.69)
	var brass:=arcade_glow(Color("#a6e8bc"))
	box(self,Vector3(0,1.84,19.95),Vector3(15.5,3.68,.24),concrete)
	box(self,Vector3(0,1.30,19.78),Vector3(2.64,2.60,.09),steel)
	for side:float in [-1.,1.]:
		box(self,Vector3(side*.61,1.22,19.70),Vector3(1.18,2.40,.075),metal)
		box(self,Vector3(side*.30,1.22,19.64),Vector3(.064,.41,.058),brass)
	box(self,Vector3(0,2.88,19.74),Vector3(3.18,.44,.105),steel)
	var sign:=Label3D.new()
	sign.name="ReturnExitSign"
	sign.text="EXIT / NORTH STREET"
	sign.font_size=44
	sign.pixel_size=.0044
	sign.modulate=Color("#e6edc3")
	sign.position=Vector3(0,2.88,19.675)
	sign.rotation.y=PI
	add_child(sign)

func set_active(active:bool)->void:
	visible=active
	_sync_activity()

func _sync_activity()->void:
	process_mode=Node.PROCESS_MODE_INHERIT if is_visible_in_tree() else Node.PROCESS_MODE_DISABLED

func arcade_glow(c:Color)->StandardMaterial3D:
	return _host.arcade_glow(c)

func mat(c:Color,rough:=.68,glow:=.0,metal:=.0)->StandardMaterial3D:
	return _host.mat(c,rough,glow,metal)

func box(parent:Node3D,at:Vector3,size:Vector3,material:Material)->MeshInstance3D:
	# Every original root-box solid translated once; skip floor tile (unwalkable
	# as cover) and visual-only grates/damp marks like the original builder.
	if parent==self and size.y>=.12 and at.y+size.y*.5>0.:
		_cover.append(AABB(ORIGIN+at-size*.5,size))
	return _host.box(parent,at,size,material)

func lamp(at:Vector3,tint:Color,energy:float,reach:float)->OmniLight3D:
	var light:=OmniLight3D.new()
	light.position=at
	light.light_color=tint
	light.light_energy=energy
	light.omni_range=reach
	add_child(light)
	return light

static func solids()->Array[AABB]:
	return _cover.duplicate()

static func valid(p:Vector3)->bool:
	var at:=p-ORIGIN
	return p.is_finite() and absf(at.x)<=WALK_X and at.z>=WALK_NEAR and at.z<=WALK_FAR

static func constrain(old:Vector3,target:Vector3)->Vector3:
	if not target.is_finite():return old
	return Vector3(clampf(target.x,ORIGIN.x-WALK_X,ORIGIN.x+WALK_X),old.y,clampf(target.z,ORIGIN.z+WALK_NEAR,ORIGIN.z+WALK_FAR))
