extends RefCounted

## Spawn at a gameplay-local position. Pickup and ammo authority stay in main.
static func guaranteed_gold(g, loc: Vector3) -> bool:
	if g.ammo_drops.size() >= 3:
		var ordinary := -1
		for i in range(g.ammo_drops.size()):
			if not g.ammo_drops[i].get_meta("firehound_max_ammo", false):
				ordinary = i
				break
		if ordinary == -1:
			# Existing guaranteed rewards remain available; never displace one.
			return true
		g.ammo_drops[ordinary].queue_free()
		g.ammo_drops.remove_at(ordinary)
	var crate := Node3D.new()
	crate.set_meta("firehound_max_ammo", true)
	g.add_child(crate)
	if g.has_method("tower_mark_local"):g.tower_mark_local(crate)
	crate.position = loc + Vector3.UP * 0.45
	var shell = g.mat(Color("#875012"), 0.38, 0.2)
	var trim = g.mat(Color("#ffbb32"), 0.31, 1.1)
	g.box(crate, Vector3.ZERO, Vector3(0.66, 0.35, 0.42), shell)
	g.box(crate, Vector3(0, 0.18, 0), Vector3(0.7, 0.07, 0.46), trim)
	for x in [-0.19, 0.19]:
		g.box(crate, Vector3(x, 0, 0), Vector3(0.055, 0.37, 0.435), trim)
	g.ammo_drops.append(crate)
	return true
