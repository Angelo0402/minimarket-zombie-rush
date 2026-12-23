extends RefCounted
## Only occupancy-tested points on the north road. A visible site is valid
## exclusively for an animated emergence, never for an instant spawn.
const Visibility = preload("res://levels/d1_spawn_visibility.gd")
const NONE := {"site": Vector3.INF, "ground": false}

# Only use these sites while the player is inside the new yard. A street-side
# player never silently recruits an actor on the other side of the cut-through.
static func inside_yard(p:Vector3)->bool:
	return p.x>=16.0 and p.x<=34.0 and p.z>=129.0 and p.z<=144.0 and absf(p.y)<2.0

# Last street block, seamless approach, and the original depot share sector 1.
# Keep broad bodies in the through aisle, not the slender train-side pockets.
static func near_depot(p:Vector3)->bool:
	return p.z>=163.65 and p.z<=198.65 and absf(p.x)<=16. and absf(p.y)<2.
static func depot_sites(radius:float)->Array[Vector3]:
	var sites:Array[Vector3]=[]
	for z:float in [150.,154.,158.,161.,165.5,168.5,172.,176.,180.,184.,188.,192.,195.8]:
		for x:float in [-3.6,0.,3.6]:
			# Original solid fence retains its outer panels either side of the connector.
			if z>=161. and z<=168.5 and absf(x)+radius>2.4:continue
			sites.append(Vector3(x,0,z))
	return sites
static func depot_clear(g:Node3D,site:Vector3,radius:float,height:float)->bool:
	if not yard_clear(g,site,radius,height):return false
	var hull:=AABB(site+Vector3(-radius,.08,-radius),Vector3(radius*2,height-.08,radius*2))
	for car in g.get("cars"):
		if hull.intersects(car.volume):return false
	return true

static func yard_sites()->Array[Vector3]:
	var sites:Array[Vector3]=[]
	for x:float in [18.0,21.0,24.0,27.0,30.0,32.0]:
		for z:float in [131.5,135.0,138.5,141.5]:
			sites.append(Vector3(x,0,z))
	return sites

static func yard_clear(g:Node3D, site:Vector3, radius:float, height:float)->bool:
	var hull:=AABB(site+Vector3(-radius,.08,-radius),Vector3(radius*2,height-.08,radius*2))
	for body:AABB in g.get("map_boxes"):
		if hull.intersects(body): return false
	return true

static func select(g: Node3D) -> Dictionary:
	var player := g.get("player") as Node3D
	var cam := g.get("camera") as Camera3D
	if not is_instance_valid(player) or not is_instance_valid(cam) or not cam.is_inside_tree():
		return NONE.duplicate()
	var p := player.global_position
	if p.z < 64.5 or (p.z > 163.65 and not near_depot(p)):
		return NONE.duplicate()
	var planes := cam.get_frustum()
	var inside := cam.global_position - cam.global_basis.z * 3.0
	var opaque: Array[AABB] = []
	var hidden_sites: Array[Vector3] = []
	var emergence_sites: Array[Vector3] = []
	var sites:Array[Vector3]=[]
	var local_yard:=inside_yard(p)
	var depot:=near_depot(p)
	if depot:sites=depot_sites(1.15)
	elif local_yard:
		sites=yard_sites()
	else:
		for iz in range(25):
			for ix in range(5):
				sites.append(Vector3((ix-2)*2.25,0,65.5+iz*4.0))
	for site in sites:
		if depot and not depot_clear(g,site,1.15,3.4):continue
		if local_yard and not yard_clear(g,site,1.15,3.4): continue
		var d := Vector2(site.x - p.x, site.z - p.z).length_squared()
		if d < 36.0 or d > 576.0 or not g.call("horde_site_clear", site):
			continue
		emergence_sites.append(site)
		# Union of two overlapping standing boxes covers taller silhouettes.
		if (Visibility.hidden(cam, planes, inside, site, opaque,1.15,3.4) if local_yard or depot else (Visibility.hidden(cam, planes, inside, site, opaque) and Visibility.hidden(cam, planes, inside, site + Vector3.UP * 1.4, opaque))):
			hidden_sites.append(site)
	if not hidden_sites.is_empty():
		return {"site": hidden_sites.pick_random(), "ground": false}
	if not emergence_sites.is_empty():
		return {"site": emergence_sites.pick_random(), "ground": true}
	return NONE.duplicate()
