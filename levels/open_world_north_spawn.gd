extends RefCounted
## Only occupancy-tested points on the north road. A visible site is valid
## exclusively for an animated emergence, never for an instant spawn.
const Visibility = preload("res://levels/d1_spawn_visibility.gd")
const NONE := {"site": Vector3.INF, "ground": false}

static func select(g: Node3D) -> Dictionary:
	var player := g.get("player") as Node3D
	var cam := g.get("camera") as Camera3D
	if not is_instance_valid(player) or not is_instance_valid(cam) or not cam.is_inside_tree():
		return NONE.duplicate()
	var p := player.global_position
	if p.z < 64.5 or p.z > 163.65:
		return NONE.duplicate()
	var planes := cam.get_frustum()
	var inside := cam.global_position - cam.global_basis.z * 3.0
	var opaque: Array[AABB] = []
	var hidden_sites: Array[Vector3] = []
	var emergence_sites: Array[Vector3] = []
	for iz in range(25):
		for ix in range(5):
			var site := Vector3((ix - 2) * 2.25, 0, 65.5 + iz * 4.0)
			var d := Vector2(site.x - p.x, site.z - p.z).length_squared()
			if d < 36.0 or d > 576.0 or not g.call("horde_site_clear", site):
				continue
			emergence_sites.append(site)
			# Union of two overlapping standing boxes covers taller silhouettes.
			if Visibility.hidden(cam, planes, inside, site, opaque) and Visibility.hidden(cam, planes, inside, site + Vector3.UP * 1.4, opaque):
				hidden_sites.append(site)
	if not hidden_sites.is_empty():
		return {"site": hidden_sites.pick_random(), "ground": false}
	if not emergence_sites.is_empty():
		return {"site": emergence_sites.pick_random(), "ground": true}
	return NONE.duplicate()
