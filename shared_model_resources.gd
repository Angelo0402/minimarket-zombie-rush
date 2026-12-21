extends RefCounted
## Shared model resources (PRUEBA, asiento Optimizacion 60fps).
## One StandardMaterial3D per (color, roughness, glow, metallic) and one
## BoxMesh per size, reused by every avatar/zombie spawn and by map boxes
## of identical size. Before this, main.mat()/box() and the lobby avatar
## builder allocated a fresh material + mesh for every part of every spawn
## (measured: 2nd walker shared 0 of 24 meshes / 10 materials with the 1st).
##
## CONTRACT: returned resources are shared. Callers must never mutate them
## (no albedo/emission/size writes after creation); duplicate() first if a
## unique variant is ever needed. Verified 2026-12-20: no caller mutates a
## mat()/box() result anywhere in the project.
## Guard: tests/model_perf_guard_smoke.gd (census + sharing + budgets).

static var _materials: Dictionary = {}
static var _box_meshes: Dictionary = {}

static func material(color: Color, rough := 0.68, glow := 0.0, metal := 0.0) -> StandardMaterial3D:
	var key := "%s|%.4f|%.4f|%.4f" % [color.to_html(), rough, glow, metal]
	if _materials.has(key):
		return _materials[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	_materials[key] = m
	return m

static func box_mesh(dim: Vector3) -> BoxMesh:
	var key := "%.4f|%.4f|%.4f" % [dim.x, dim.y, dim.z]
	if _box_meshes.has(key):
		return _box_meshes[key]
	var geom := BoxMesh.new()
	geom.size = dim
	_box_meshes[key] = geom
	return geom

static func cache_sizes() -> Dictionary:
	return {"materials": _materials.size(), "box_meshes": _box_meshes.size()}
