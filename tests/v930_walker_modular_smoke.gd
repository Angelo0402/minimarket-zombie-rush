extends SceneTree

const Head = preload("res://art/enemies/walker_head_mesh.gd")
const Torso = preload("res://art/enemies/walker_torso_mesh.gd")

func _initialize() -> void:
	call_deferred("run")

func fail(reason: String) -> void:
	print("MODULAR FAIL: ", reason)
	quit(1)

func run() -> void:
	var palettes := {}
	for ordinal in range(20):
		var variant:=ordinal%5
		var detail:=floori(ordinal/5.0)
		var head: ArrayMesh = Head.build(true, variant, detail)
		var torso: ArrayMesh = Torso.build(true, variant)
		if not head or not torso or head.get_surface_count() != 1 or torso.get_surface_count() != 1:
			fail("builder variant missing")
			return
		if head != Head.build(true, variant, detail) or torso != Torso.build(true, variant):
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
		var face:=head.surface_get_arrays(0)
		colors.append(hash(face[Mesh.ARRAY_VERTEX]))
		colors.append(hash(face[Mesh.ARRAY_COLOR]))
		palettes[var_to_str(colors)] = true
	if Head.build(true,4,99)!=Head.build(true,4,3) or Head.build(false,4,3)!=Head.build(false) or Head.cache.size()>21:
		fail("cache unbounded")
		return
	if palettes.size() != 20:
		fail("synthetic enumeration did not yield twenty distinct combinations")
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
			var detail:int=actor.get_meta(&"d1_walker_face",-1)
			if detail!=0 or variant < 0 or variant >= 5 or actor.get_meta("hp")!=game.WALKER_HP:
				fail("live walker missing valid variant metadata")
				return
			var head := actor.find_child("WalkerHead", true, false) as MeshInstance3D
			var torso := actor.find_child("WalkerTorso", true, false) as MeshInstance3D
			var rig := actor.find_child("CharacterSkeleton", true, false) as Skeleton3D
			if not head or not torso or not rig or not rig.scale.is_equal_approx(Vector3.ONE * 0.88):
				fail("live walker rig or organic art missing")
				return
			if head.mesh != Head.build(true, variant, detail) or torso.mesh != Torso.build(true, variant):
				fail("live anatomy does not match the cached selected variant")
				return
			observed[id] = variant
		if observed.size() >= 2:
			if not observed.values().has(0) or not observed.values().has(1):
				fail("initial live walkers look identical")
				return
			# Deliberately seed boundary counters through the production spawn method;
			# these are not natural sightings from this playthrough.
			var seeded := {}
			for ordinal: int in [4,5,19,20]:
				game.horde_spawned=ordinal
				game.spawn_wave_actor("walker",Vector3(2.0,0.0,15.0),0)
				var seeded_actor: Node3D=game.wave_actors.back()
				var look:int=seeded_actor.get_meta(&"d1_walker_look",-1)
				var face_index:int=seeded_actor.get_meta(&"d1_walker_face",-1)
				var seed_head:=seeded_actor.find_child("WalkerHead",true,false) as MeshInstance3D
				if look!=ordinal%5 or face_index!=floori(posmod(ordinal,20)/5.0) or not seed_head or seed_head.mesh!=Head.build(true,look,face_index):
					fail("production spawn did not advance or wrap the modular face index")
					return
				seeded[ordinal]=Vector2i(look,face_index)
			print("MODULAR PASS: actual Title → Play wave=", game.wave, " natural variants=", observed.values(), "; seeded spawn pairs=",seeded,"; builder combination count=", palettes.size())
			quit(0)
			return
		await process_frame
	fail("did not observe two natural walkers")
