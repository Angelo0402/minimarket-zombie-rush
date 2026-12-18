extends Node3D
## An extension of District 1, not a standalone mode.
## Region meshes are independent of the original district/transition logic.
const START_Z:=62.55
const GAS_Z:=64.0
const CITY_Z:=105.0
const DOWNTOWN_Z:=153.0
const RIVERFRONT_Z:=194.0
const END_Z:=234.2
const WEST:=-22.0
const EAST:=22.0
const ENTRY_HALF:=2.8
const SAFE_ENEMY_Z:=61.45
const BODY_RADIUS:=0.28
const EastWalk:=preload("res://levels/open_world_walkway.gd")
const Riverfront:=preload("res://levels/riverfront_extension.gd")
const PHARMACY_PATH:="res://levels/riverfront_pharmacy.gd"
const GAS_PATH:="res://levels/day_gas_station.gd"
const CITY_PATH:="res://levels/day_arcadia.gd"
const DOWNTOWN_PATH:="res://levels/day_downtown.gd"
var extra_cover:Array[AABB]=[]
var current_zone:=0
var game:Node3D

func install(g:Node3D,env:WorldEnvironment)->void:
	game=g
	name="ConnectedDayExteriors"
	g.add_child(self)
	var first:int=g.map_boxes.size()
	var tarmac:Material=g.mat(Color("#494b4f"),0.80)
	var shoulder:Material=g.mat(Color("#96948c"),0.87)
	var line:Material=g.mat(Color("#cfb566"),0.80)
	g.box(self,Vector3(0,-0.105,63.85),Vector3(6.2,0.16,2.85),tarmac)
	g.box(self,Vector3(0,-0.125,104.98),Vector3(44.1,0.15,2.35),tarmac)
	for x in [-3.6,3.6]:
		g.box(self,Vector3(float(x),-0.047,63.7),Vector3(1.2,0.075,2.6),shoulder)
		g.box(self,Vector3(float(x)*0.65,0.004,63.6),Vector3(0.09,0.018,2.4),line)
	for pair in [[GAS_PATH,84.5,41.1],[CITY_PATH,129.0,48.1],[DOWNTOWN_PATH,173.5,41.1]]:
		var path:=String(pair[0])
		if ResourceLoader.exists(path):
			var area:Script=load(path)
			area.build(g)
		else:
			# A floor keeps texture/lighting seats testable before art arrives.
			g.box(self,Vector3(0,-0.147,float(pair[1])),Vector3(44.2,0.16,float(pair[2])),tarmac)
	EastWalk.build(g)
	Riverfront.build(g)
	if ResourceLoader.exists(PHARMACY_PATH):
		var pharmacy:Script=load(PHARMACY_PATH)
		pharmacy.build(g)
	for i in range(first,g.map_boxes.size()):
		extra_cover.push_back(g.map_boxes[i])
	preload("res://lighting/day_exterior_light.gd").install(g,env)
	refresh_zone(g.player.position.z)

func refresh_zone(z:float)->void:
	var next:=zone_at(z)
	if next==current_zone:
		return
	current_zone=next
	game.set_meta("day_exterior_zone",next)

static func zone_at(z:float)->int:
	if z>=RIVERFRONT_Z:
		return 4
	if z>=DOWNTOWN_Z:
		return 3
	if z>=CITY_Z:
		return 2
	if z>=GAS_Z:
		return 1
	return 0

func guidance_text()->String:
	if game.player.position.x>EastWalk.INNER+0.22:
		return "EAST WALK  •  Sunline / Arcadia"
	match current_zone:
		1: return "SUNLINE FUEL  •  Explore the station"
		2: return "ARCADIA  •  Follow NE 2nd St"
		3: return "DOWNTOWN  •  Rivera Transit"
		4: return "RIVERFRONT  •  Quay and Transit Pavilion"
	return ""

func constrain(old:Vector3,target:Vector3)->Vector3:
	var p:=target
	p.x=clampf(p.x,WEST,EastWalk.EAST)
	p.z=minf(p.z,END_Z)
	# Keep the visible wall opening honest even during a low-FPS dash.
	if not EastWalk.accepts(p) or crosses_entry_wall(old,p) or blocked(old,p):
		var along:=Vector3(old.x,p.y,p.z)
		if EastWalk.accepts(along) and not crosses_entry_wall(old,along) and not blocked(old,along):
			return along
		along=Vector3(p.x,p.y,old.z)
		if EastWalk.accepts(along) and not crosses_entry_wall(old,along) and not blocked(old,along):
			return along
		return old
	return p

func crosses_entry_wall(a:Vector3,b:Vector3)->bool:
	var aa:=Vector3(a.x,0.62,a.z)
	var bb:=Vector3(b.x,0.62,b.z)
	for sign_value in [-1,1]:
		var x0:float=-26.0 if sign_value<0 else ENTRY_HALF
		var wall:=AABB(Vector3(x0,0,62.76),Vector3(26.0-ENTRY_HALF,5.4,0.72)).grow(BODY_RADIUS)
		if wall.has_point(bb) or wall.intersects_segment(aa,bb)!=null:
			return true
	return false

func blocked(a:Vector3,b:Vector3)->bool:
	var aa:=Vector3(a.x,0.62,a.z)
	var bb:=Vector3(b.x,0.62,b.z)
	for shape in extra_cover:
		var wall:=shape.grow(BODY_RADIUS)
		if wall.has_point(bb) or wall.intersects_segment(aa,bb)!=null:
			return true
	return false
