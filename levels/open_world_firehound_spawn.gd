extends RefCounted
## Open-world street-level firehounds only. Never substitute a visible site.
const Visibility = preload("res://levels/d1_spawn_visibility.gd")
const Block = preload("res://levels/market_block_expansion.gd")

const Yard=preload("res://levels/open_world_north_spawn.gd")

static func select(g: Node3D) -> Vector3:
	var player := g.get("player") as Node3D
	var cam := g.get("camera") as Camera3D
	if not is_instance_valid(player) or not is_instance_valid(cam) or not cam.is_inside_tree():
		return Vector3.INF
	var p := player.global_position
	if absf(p.y) > 2.0 or (p.x > 16.0 and not Yard.inside_yard(p)):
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
	var local_yard:=Yard.inside_yard(p)
	var depot:=Yard.near_depot(p)
	if depot:sites=Yard.depot_sites(1.10)
	elif local_yard: sites=Yard.yard_sites()
	var planes := cam.get_frustum()
	var interior := cam.global_position - cam.global_basis.z * 3.0
	var cover: Array[AABB] = g.get("d1_opaque_spawn_cover")
	var safe: Array[Vector3] = []
	for site in sites:
		if g.has_method("window_stockroom_blocked") and g.window_stockroom_blocked(site,1.10):continue
		if depot and not Yard.depot_clear(g,site,1.10,1.35):continue
		if local_yard and not Yard.yard_clear(g,site,1.10,1.35): continue
		var dist := site.distance_squared_to(p)
		if dist < 49.0 or dist > 576.0 or not g.call("horde_site_clear", site):
			continue
		# A yaw-independent box includes the longer horizontal muzzle and tail.
		if Visibility.hidden(cam, planes, interior, site, cover,1.10,1.35):
			safe.append(site)
	# The road ends here; both sidewalks are on the playable side of the fence.
	if safe.is_empty() and not depot and not local_yard and p.z >= 150.0:
		for x: float in [-7.0, 7.0]:
			for z: float in [157.0, 159.5, 162.0]:
				var site := Vector3(x, 0.0, z)
				var d2 := p.distance_squared_to(site)
				if d2 < 49.0 or d2 > 576.0 or not g.call("horde_site_clear", site):
					continue
				if not g.call("d1_standing_hull_clear", site, 1.10, 1.35):
					continue
				if Visibility.hidden(cam, planes, interior, site, cover, 1.10, 1.35):
					safe.append(site)
	return Vector3.INF if safe.is_empty() else safe.pick_random()
