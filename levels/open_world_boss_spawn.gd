extends RefCounted
## Open-world street-level round 11 boss. Never substitute a visible site.
const Visibility = preload("res://levels/d1_spawn_visibility.gd")
const North:=preload("res://levels/open_world_north_spawn.gd")
const Block = preload("res://levels/market_block_expansion.gd")

static func select(g: Node3D) -> Vector3:
	var player := g.get("player") as Node3D
	var cam := g.get("camera") as Camera3D
	if not is_instance_valid(player) or not is_instance_valid(cam) or not cam.is_inside_tree():
		return Vector3.INF
	var p := player.global_position
	var yard:=preload("res://levels/open_world_north_spawn.gd").inside_yard(p)
	if absf(p.y) > 2.0 or (p.x > 16.0 and not yard):
		return Vector3.INF
	var sites: Array[Vector3] = []
	for x: float in [-3.5, 0.0, 3.5]:
		for z: float in [-5.5, -1.5, 3.5, 6.0]:
			sites.append(Vector3(x, 0, z))
	for x: float in [-4.25, 0.0, 4.25, 9.15]:
		for z: float in [12.0, 15.9, 18.6, 24.15, 27.35]:
			sites.append(Vector3(x, 0, z))
	for waypoint: Vector2 in Block.WAYPOINTS:
		sites.append(Vector3(waypoint.x, 0, waypoint.y))
	for iz in range(25):
		for x: float in [-4.5, 0.0, 4.5]:
			sites.append(Vector3(x, 0, 65.5 + iz * 4.0))
	var depot:=North.near_depot(p)
	if depot:sites=North.depot_sites(1.55)
	elif yard:
		sites.clear()
		for x:float in [17.65,19.5,22.,25.,28.,30.,32.]:
			# Spawn in the through aisle, not in visually clear pockets behind containers.
			var candidate:=Vector3(x,0,135.0)
			if preload("res://levels/open_world_north_spawn.gd").yard_clear(g,candidate,1.55,3.9):
				sites.append(candidate)
	var planes := cam.get_frustum()
	var interior := cam.global_position - cam.global_basis.z * 3.0
	var cover: Array[AABB] = g.get("d1_opaque_spawn_cover")
	var safe: Array[Vector3] = []
	for site in sites:
		if depot and not North.depot_clear(g,site,1.55,3.90):continue
		var dist := site.distance_squared_to(p)
		if dist < 100.0 or dist > 576.0 or not _fits(g, site):
			continue
		# Include head, shoulder span, arm swing and animation margin.
		if Visibility.hidden(cam, planes, interior, site, cover, 1.55, 3.90):
			safe.append(site)
	return Vector3.INF if safe.is_empty() else safe.pick_random()

static func _fits(g: Node3D, site: Vector3) -> bool:
	if not g.call("horde_site_clear", site):
		return false
	# Volume test also catches props and overhead obstacles missed by a single waist sample.
	var volume := AABB(site + Vector3(-1.25, 0.06, -1.25), Vector3(2.50, 3.64, 2.50))
	for body: AABB in g.get("map_boxes"):
		if volume.intersects(body):
			return false
	for car in g.get("cars"):
		if volume.intersects(car.volume):
			return false
	for actor in g.get("wave_actors"):
		if is_instance_valid(actor) and site.distance_squared_to(actor.position) < 9.0:
			return false
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			if not g.call("horde_site_clear", site + Vector3(x, 0, z)):
				return false
	return true
