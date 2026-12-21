extends SceneTree

const Head = preload("res://art/enemies/walker_head_mesh.gd")
const Torso = preload("res://art/enemies/walker_torso_mesh.gd")

func _initialize() -> void:
	call_deferred("run")

func fail(reason: String) -> void:
	print("ARCHETYPE FAIL: ", reason)
	quit(1)

func run() -> void:
	var palettes := {}
	for variant in range(5):
		var head: ArrayMesh = Head.build(true, variant)
		var torso: ArrayMesh = Torso.build(true, variant)
		if not head or not torso or head.get_surface_count() != 1 or torso.get_surface_count() != 1:
			fail("builder variant missing")
			return
		if head != Head.build(true, variant) or torso != Torso.build(true, variant):
			fail("builder did not reuse selected variant")
			return
		for mesh in [head,torso]:
			var mat: Material = mesh.surface_get_material(0)
			if not mat or mat.next_pass!=null:
				fail("unexpected material pass")
				return
		var cap_indices := 12 if variant==1 else 0
		if head.surface_get_array_index_len(0)!=Head.build(true).surface_get_array_index_len(0)+cap_indices or torso.surface_get_array_index_len(0)!=Torso.build(true).surface_get_array_index_len(0):
			fail("geometry budget changed")
			return
		var colors := []
		for surface in torso.get_surface_count():
			var vertex_colors: PackedColorArray = torso.surface_get_arrays(surface)[Mesh.ARRAY_COLOR]
			colors.append(hash(vertex_colors))
		palettes[var_to_str(colors)] = true
	if palettes.size() != 5:
		fail("synthetic enumeration did not yield five distinct palettes")
		return
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var game = current_scene
	var observed := {}
	for tick in range(2200):
		for actor in game.wave_actors:
			if not is_instance_valid(actor) or not actor.has_meta(&"d1_distance_gait"):
				continue
			var id: int = actor.get_instance_id()
			if observed.has(id):
				continue
			var variant: int = actor.get_meta(&"d1_walker_look", -1)
			if variant < 0 or variant >= 5 or actor.get_meta("hp")!=game.WALKER_HP:
				fail("live walker missing valid variant metadata")
				return
			var head := actor.find_child("WalkerHead", true, false) as MeshInstance3D
			var torso := actor.find_child("WalkerTorso", true, false) as MeshInstance3D
			var rig := actor.find_child("CharacterSkeleton", true, false) as Skeleton3D
			if not head or not torso or not rig or not rig.scale.is_equal_approx(Vector3.ONE * 0.88):
				fail("live walker rig or organic art missing")
				return
			if head.mesh != Head.build(true, variant) or torso.mesh != Torso.build(true, variant):
				fail("live anatomy does not match the cached selected variant")
				return
			observed[id] = variant
		if observed.size() >= 2:
			if observed.values()[0] == observed.values()[1]:
				fail("initial live walkers look identical")
				return
			print("ARCHETYPE PASS: actual Title → Play wave=", game.wave, " natural variants=", observed.values(), "; synthetic builder palette count=", palettes.size())
			quit(0)
			return
		await process_frame
	fail("did not observe two natural walkers")
