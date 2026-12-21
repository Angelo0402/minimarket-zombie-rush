class_name DistrictStreaming
extends Node3D
## District streaming for the giant connected city (ambiente only).
##
## One shared system: districts load/unload by viewer distance, render at
## NEAR/MID/FAR detail, and are culled (loaded but not drawn) inside the
## hysteresis band instead of being freed and reloaded on every border cross.
##
## Budgets are hard caps, not hints: at most [member max_loaded_districts]
## districts resident and at most [member max_nodes_budget] estimated nodes
## across all resident districts. A nearer district may evict the farthest
## resident one to fit; it never exceeds the budget to do so.
##
## No per-frame allocations: district data lives in parallel packed arrays
## sized at registration time, the tick runs on an interval (not every
## frame), selection is a bounded linear scan (no sorting, no temp arrays),
## and geometry/detail node lists are cached once when a district loads.
## The only allocating work is the bounded load/unload transition itself
## (at most [member max_loads_per_tick] / [member max_unloads_per_tick]).
##
## LOD is applied through the engine: GeometryInstance3D visibility ranges
## (visibility_range_end + margin fade) so the renderer culls per instance,
## plus cached detail nodes (group "lod_detail", hidden at FAR; group
## "lod_mid", hidden past MID) and shadow casting off at FAR.
##
## Distances are edge distances: center distance minus district radius, so
## a big district starts loading before the viewer reaches its center.
## Pure decision helpers are static so tests can pin the hysteresis and
## budget rules without a scene.

signal district_loaded(id: StringName)
signal district_unloaded(id: StringName)
signal district_lod_changed(id: StringName, lod: int)

enum State { UNLOADED, LOADING, LOADED, FAILED }
enum Lod { HIDDEN, FAR, MID, NEAR }

## Start loading when the viewer is this close (edge distance, meters).
@export var load_radius: float = 90.0
## Free only past this distance. Must exceed load_radius: the gap is the
## hysteresis band where a district stays resident but culled.
@export var unload_radius: float = 120.0
## Full detail inside this distance.
@export var near_radius: float = 35.0
## Medium detail inside this distance; FAR detail out to load_radius.
@export var mid_radius: float = 65.0
## Dead band around every LOD border so detail never flickers on a line.
@export var lod_hysteresis: float = 6.0
## Hard cap on resident (loaded + loading) districts.
@export var max_loaded_districts: int = 5
## Hard cap on estimated nodes across resident districts.
@export var max_nodes_budget: int = 4000
## Bounded transitions per tick: spreads instantiate/free cost over time.
@export var max_loads_per_tick: int = 1
@export var max_unloads_per_tick: int = 1
## Seconds between streaming ticks. Distance checks do not need 60 Hz.
@export var tick_interval: float = 0.25
## Optional viewer override; defaults to the active Camera3D.
@export var viewer_path: NodePath

# Parallel packed arrays, one slot per registered district. Grown only in
# register_* (setup time), never in the tick.
var _ids: Array[StringName] = []
var _centers := PackedVector3Array()
var _radii := PackedFloat32Array()
var _costs := PackedInt32Array()
var _states := PackedInt32Array()
var _lods := PackedInt32Array()
var _paths := PackedStringArray()
var _instances: Array[Node3D] = []
var _geometry: Array = [] # Array[Array[GeometryInstance3D]], cached at load
var _detail: Array = [] # Array[Array[Node3D]] group lod_detail, cached
var _mid_only: Array = [] # Array[Array[Node3D]] group lod_mid, cached
var _dist_sq := PackedFloat32Array() # scratch, rewritten every tick

var _viewer: Node3D
var _tick_accum: float = 0.0
var _nodes_used: int = 0
var _resident: int = 0


# --- Pure decisions (unit-tested, no scene needed) -------------------------

## Hysteresis load decision: load at load_radius, keep until unload_radius.
static func wants_resident(edge_dist: float, resident: bool, load_r: float, unload_r: float) -> bool:
	if resident:
		return edge_dist <= unload_r
	return edge_dist <= load_r


## LOD tier for a distance, with a dead band around each border: crossing
## inward must beat border - hysteresis, crossing outward border + hysteresis.
static func lod_for_distance(edge_dist: float, near_r: float, mid_r: float, load_r: float, current: int, hysteresis: float) -> int:
	var tier: int = Lod.HIDDEN
	if edge_dist <= near_r:
		tier = Lod.NEAR
	elif edge_dist <= mid_r:
		tier = Lod.MID
	elif edge_dist <= load_r:
		tier = Lod.FAR
	if tier == current:
		return tier
	if tier > current:
		# Moving closer: require beating the inner border by the dead band,
		# unless coming from HIDDEN (first show must not wait).
		if current == Lod.HIDDEN:
			return tier
		var border: float = near_r if tier == Lod.NEAR else mid_r
		return tier if edge_dist <= border - hysteresis else current
	# Moving away: hold the current tier until past its border + dead band.
	var hold: float = near_r if current == Lod.NEAR else (mid_r if current == Lod.MID else load_r)
	return current if edge_dist <= hold + hysteresis else tier


static func fits_budget(used: int, cost: int, budget: int) -> bool:
	return used + cost <= budget


## Edge distance from viewer to a district sphere. Never negative.
static func edge_distance(viewer_pos: Vector3, center: Vector3, radius: float) -> float:
	return maxf(0.0, viewer_pos.distance_to(center) - radius)


# --- Registration (setup time; allocations allowed here) -------------------

## Register a district backed by a PackedScene loaded on a thread.
func register_district(id: StringName, center: Vector3, scene_path: String, node_cost: int, radius: float = 0.0) -> bool:
	if _index_of(id) >= 0 or scene_path.is_empty() or node_cost < 0:
		return false
	_append_slot(id, center, radius, node_cost)
	_paths[_paths.size() - 1] = scene_path
	return true


## Register a district built in code (procedural ambiente). The node is
## adopted now but kept hidden/culled until the viewer comes in range;
## unloading frees it, so pass a fresh node per registration.
func register_district_node(id: StringName, center: Vector3, node: Node3D, node_cost: int, radius: float = 0.0) -> bool:
	if _index_of(id) >= 0 or node == null or node_cost < 0:
		return false
	_append_slot(id, center, radius, node_cost)
	var i: int = _ids.size() - 1
	_instances[i] = node
	_resident += 1
	_nodes_used += node_cost
	add_child(node)
	_finish_load(i)
	return true


func set_viewer(viewer: Node3D) -> void:
	_viewer = viewer


func state_of(id: StringName) -> int:
	var i: int = _index_of(id)
	return _states[i] if i >= 0 else State.UNLOADED


func lod_of(id: StringName) -> int:
	var i: int = _index_of(id)
	return _lods[i] if i >= 0 else Lod.HIDDEN


func nodes_used() -> int:
	return _nodes_used


func resident_count() -> int:
	return _resident


# --- Tick ------------------------------------------------------------------

func _ready() -> void:
	if not viewer_path.is_empty():
		_viewer = get_node_or_null(viewer_path) as Node3D
	set_process(true)


func _process(delta: float) -> void:
	_tick_accum += delta
	if _tick_accum < tick_interval:
		return
	_tick_accum = 0.0
	var viewer: Node3D = _viewer
	if viewer == null:
		viewer = get_viewport().get_camera_3d()
	if viewer != null:
		update_streaming(viewer.global_position)


## One streaming tick for an explicit viewer position. Public so gameplay
## (or a test) can drive it deterministically; allocates nothing itself.
func update_streaming(viewer_pos: Vector3) -> void:
	var n: int = _ids.size()
	for i in n:
		var d: float = edge_distance(viewer_pos, _centers[i], _radii[i])
		_dist_sq[i] = d * d
	_poll_loading()
	_unload_pass()
	_load_pass()
	_lod_pass()


func _poll_loading() -> void:
	for i in _ids.size():
		if _states[i] != State.LOADING:
			continue
		match ResourceLoader.load_threaded_get_status(_paths[i]):
			ResourceLoader.THREAD_LOAD_LOADED:
				var packed := ResourceLoader.load_threaded_get(_paths[i]) as PackedScene
				if packed == null:
					_fail(i)
					continue
				var node := packed.instantiate() as Node3D
				if node == null:
					_fail(i)
					continue
				_instances[i] = node
				add_child(node)
				_finish_load(i)
			ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				_fail(i)


func _unload_pass() -> void:
	var done: int = 0
	# Farthest first, bounded per tick, plain scan (no sort, no temp array).
	while done < max_unloads_per_tick:
		var worst: int = -1
		var worst_sq: float = -1.0
		for i in _ids.size():
			if _states[i] == State.UNLOADED or _states[i] == State.LOADING:
				continue
			var d: float = sqrt(_dist_sq[i])
			var resident: bool = _states[i] == State.LOADED or _states[i] == State.FAILED
			if wants_resident(d, resident, load_radius, unload_radius):
				continue
			if _dist_sq[i] > worst_sq:
				worst_sq = _dist_sq[i]
				worst = i
		if worst < 0:
			return
		_unload(worst)
		done += 1


func _load_pass() -> void:
	var done: int = 0
	while done < max_loads_per_tick:
		# Nearest unloaded district that wants to be resident.
		var best: int = -1
		var best_sq: float = INF
		for i in _ids.size():
			# Empty path = code-built district already freed on unload;
			# it cannot reload itself, the caller re-registers a fresh node.
			if _states[i] != State.UNLOADED or _paths[i].is_empty():
				continue
			if sqrt(_dist_sq[i]) > load_radius:
				continue
			if _dist_sq[i] < best_sq:
				best_sq = _dist_sq[i]
				best = i
		if best < 0:
			return
		if not _make_room(best):
			return # budget full of nearer districts; retry next tick
		_begin_load(best)
		done += 1


## Enforce both budgets for candidate `best`, evicting strictly farther
## resident districts if needed. False = cannot fit without breaking cap.
func _make_room(best: int) -> bool:
	while _resident >= max_loaded_districts or not fits_budget(_nodes_used, _costs[best], max_nodes_budget):
		var farthest: int = -1
		var farthest_sq: float = _dist_sq[best] # only evict strictly farther
		for i in _ids.size():
			if _states[i] != State.LOADED:
				continue
			if _dist_sq[i] > farthest_sq:
				farthest_sq = _dist_sq[i]
				farthest = i
		if farthest < 0:
			return false
		_unload(farthest)
	return true


func _lod_pass() -> void:
	for i in _ids.size():
		if _states[i] != State.LOADED:
			continue
		var tier: int = lod_for_distance(sqrt(_dist_sq[i]), near_radius, mid_radius, load_radius, _lods[i], lod_hysteresis)
		if tier != _lods[i]:
			_apply_lod(i, tier)


# --- Transitions -------------------------------------------------------------

func _begin_load(i: int) -> void:
	_resident += 1
	_nodes_used += _costs[i]
	if ResourceLoader.load_threaded_request(_paths[i], "PackedScene") != OK:
		_fail(i)
		return
	_states[i] = State.LOADING


func _finish_load(i: int) -> void:
	_states[i] = State.LOADED
	_cache_nodes(i)
	_lods[i] = Lod.HIDDEN
	_apply_lod(i, lod_for_distance(sqrt(_dist_sq[i]), near_radius, mid_radius, load_radius, Lod.HIDDEN, lod_hysteresis))
	district_loaded.emit(_ids[i])


func _fail(i: int) -> void:
	# Counted as resident until the viewer leaves the unload radius, so a
	# broken scene is retried once per visit, never spammed every tick.
	_states[i] = State.FAILED


func _unload(i: int) -> void:
	if _states[i] == State.LOADED or _states[i] == State.FAILED:
		_resident -= 1
		_nodes_used -= _costs[i]
	_states[i] = State.UNLOADED
	_lods[i] = Lod.HIDDEN
	_geometry[i] = []
	_detail[i] = []
	_mid_only[i] = []
	if _instances[i] != null:
		_instances[i].queue_free()
		_instances[i] = null
	district_unloaded.emit(_ids[i])


func _cache_nodes(i: int) -> void:
	var geometry: Array[GeometryInstance3D] = []
	var detail: Array[Node3D] = []
	var mid_only: Array[Node3D] = []
	var stack: Array[Node] = [_instances[i]]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is GeometryInstance3D:
			geometry.append(node)
		if node is Node3D:
			if node.is_in_group("lod_detail"):
				detail.append(node)
			elif node.is_in_group("lod_mid"):
				mid_only.append(node)
		for child in node.get_children():
			stack.append(child)
	_geometry[i] = geometry
	_detail[i] = detail
	_mid_only[i] = mid_only


## Apply a LOD tier: engine visibility range per instance + cached detail
## visibility + root culling at HIDDEN. Runs only on tier change.
func _apply_lod(i: int, tier: int) -> void:
	_lods[i] = tier
	var root: Node3D = _instances[i]
	if root == null:
		return
	root.visible = tier != Lod.HIDDEN
	# Engine-side culling range: 0 disables the range (always drawn while
	# the district is shown); MID/FAR cap drawing at the unload border
	# with a fade margin so instances pop out softly, not abruptly.
	var range_end: float = 0.0 if tier == Lod.NEAR else unload_radius
	var shadow: GeometryInstance3D.ShadowCastingSetting = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if tier == Lod.FAR
		else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	)
	for geo: GeometryInstance3D in _geometry[i]:
		geo.visibility_range_end = range_end
		geo.visibility_range_end_margin = lod_hysteresis
		geo.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		geo.cast_shadow = shadow
	for node: Node3D in _detail[i]:
		node.visible = tier == Lod.NEAR
	for node: Node3D in _mid_only[i]:
		node.visible = tier == Lod.NEAR or tier == Lod.MID
	district_lod_changed.emit(_ids[i], tier)


# --- Internals ---------------------------------------------------------------

func _append_slot(id: StringName, center: Vector3, radius: float, node_cost: int) -> void:
	_ids.append(id)
	_centers.append(center)
	_radii.append(maxf(0.0, radius))
	_costs.append(node_cost)
	_states.append(State.UNLOADED)
	_lods.append(Lod.HIDDEN)
	_paths.append("")
	_instances.append(null)
	_geometry.append([])
	_detail.append([])
	_mid_only.append([])
	_dist_sq.append(INF)


func _index_of(id: StringName) -> int:
	for i in _ids.size():
		if _ids[i] == id:
			return i
	return -1
