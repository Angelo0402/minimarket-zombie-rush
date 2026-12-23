extends Node3D
## Adapter for the original District 4 set. No street collision registry, lighting
## controller, wave director or scene transition is installed by this sector.
const Boiler:=preload("res://levels/boiler_tunnels.gd")
const ORIGIN:=Vector3(92.5,0,78)
const ENTRY:=ORIGIN+Vector3(0,0,17.8)
const WALK_X:=6.2
const WALK_NEAR:=-7.05
const WALK_FAR:=19.4
static var _cover:Array[AABB]=[]
var overhead_beams:Array=[]
var _host:Node3D
var _art:Node3D

static func build(g:Node3D)->Node3D:
	if g.has_node("OpenWorldBoilerSector"):
		return g.get_node("OpenWorldBoilerSector")
	var sector=new()
	sector.name="OpenWorldBoilerSector"
	sector.position=ORIGIN
	sector._host=g
	sector.visible=false
	g.add_child(sector)
	sector._art=Boiler.new()
	sector._art.name="OriginalBoilerTunnels"
	sector.add_child(sector._art)
	_cover.clear()
	sector._art.build(sector)
	sector._return_bulkhead()
	sector.visibility_changed.connect(sector._sync_activity)
	sector._sync_activity()
	return sector

func _return_bulkhead()->void:
	# Outer service bulkhead closes the original set's open campaign entrance.
	# Its plated hatch is the visible target for the shared portal interaction.
	var concrete:=mat(Color("#474750"),.82)
	var metal:=mat(Color("#72584e"),.55,.12,.28)
	var steel:=mat(Color("#353848"),.8)
	var brass:=mat(Color("#f9b874"),.48,1.10)
	box(self,Vector3(0,1.84,19.95),Vector3(15.5,3.68,.24),concrete)
	box(self,Vector3(0,1.30,19.78),Vector3(2.64,2.60,.09),steel)
	for side:float in [-1.,1.]:
		box(self,Vector3(side*.61,1.22,19.70),Vector3(1.18,2.40,.075),metal)
		box(self,Vector3(side*.30,1.22,19.64),Vector3(.064,.41,.058),brass)
	box(self,Vector3(0,2.88,19.74),Vector3(3.18,.44,.105),steel)
	var sign:=Label3D.new()
	sign.name="ReturnExitSign"
	sign.text="EXIT / SERVICE YARD"
	sign.font_size=44
	sign.pixel_size=.0044
	sign.modulate=Color("#ffe0a0")
	sign.position=Vector3(0,2.88,19.675)
	sign.rotation.y=PI
	add_child(sign)

func set_active(active:bool)->void:
	visible=active
	_sync_activity()

func _sync_activity()->void:
	if is_instance_valid(_art):
		_art.set_process(is_visible_in_tree())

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

func block_sign(words:String,at:Vector3,tint:Color,pixel_scale:=.008)->void:
	var sign:=Label3D.new()
	sign.text=words
	sign.position=at
	sign.font_size=48
	sign.pixel_size=minf(pixel_scale,.0055)
	sign.modulate=tint
	add_child(sign)

static func solids()->Array[AABB]:
	return _cover.duplicate()

static func valid(p:Vector3)->bool:
	var at:=p-ORIGIN
	return p.is_finite() and absf(at.x)<=WALK_X and at.z>=WALK_NEAR and at.z<=WALK_FAR

static func constrain(old:Vector3,target:Vector3)->Vector3:
	if not target.is_finite():return old
	return Vector3(clampf(target.x,ORIGIN.x-WALK_X,ORIGIN.x+WALK_X),old.y,clampf(target.z,ORIGIN.z+WALK_NEAR,ORIGIN.z+WALK_FAR))
