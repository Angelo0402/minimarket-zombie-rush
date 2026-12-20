extends SceneTree
## Bloque8 unificada6 smoke: seams de integracion unificada5 f3db7af
## + gameplay a0e9c43 (endless/revive) + hellhound arte-b7 (GLB CC0).
## Un solo sistema: stats dog en RoundDirector, visual GLB con fallback
## procedural build_dog, motion GLB Run/Death, night audio dogs.
const D := preload("res://coop/round_director.gd")
var fails: Array[String] = []
func check(n: String, c: bool) -> void:
	print("B8 ", n, "=", c)
	if not c:
		fails.append(n)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	# Stats unificados: tuning arte-b7 en el director (fuente unica).
	var st: Dictionary = D.stats_for("dog")
	check("dog_stats_unified", int(st.hp) == 3 and float(st.speed) == 3.35 and int(st.damage) == 12 and float(st.reach) == 1.18)
	check("hellhound_license", FileAccess.file_exists("res://assets/hellhound/LICENSE-CC0.txt") and FileAccess.file_exists("res://assets/hellhound/hellhound.glb"))
	var imp := FileAccess.get_file_as_string("res://assets/hellhound/hellhound_grey.png.import")
	check("hellhound_texture_etc2_512", imp.contains("compress/mode=2") and imp.contains("process/size_limit=512"))
	var g = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	g.set_process(false)
	await process_frame
	# Unificada5 sigue viva: night audio + props decimados.
	check("night_audio_alive", is_instance_valid(g.night_audio) and g.night_audio.dog.stream != null)
	var props: Node = g.get_node_or_null("Cc0Props")
	check("props_alive", props != null and props.get_child_count() >= 16)
	# Gameplay a0e9c43 sigue vivo: endless + revive authority.
	check("endless_revive_alive", g.has_method("start_endless") and FileAccess.file_exists("res://coop/revive.gd"))
	# Hellhound real por la ruta de ronda especial (dogs 5).
	var info: Dictionary = g.start_special_round(5)
	var glb_dogs := 0
	var dog: Node3D = null
	for a in g.wave_actors:
		if a.get_meta("kind", "") == "dog" and bool(a.get_meta("is_glb", false)):
			glb_dogs += 1
			dog = a
	check("dogs5_hellhound_glb", info.phase == "dogs" and glb_dogs >= 3 and g.night_audio.dog_count == 1)
	var skel: Skeleton3D = dog.find_child("Skeleton3D", true, false) if dog else null
	var ap: AnimationPlayer = dog.find_child("AnimationPlayer", true, false) if dog else null
	check("hellhound_rig_clips", skel != null and skel.get_bone_count() >= 40 and ap != null and ap.get_animation_list().size() >= 12 and ap.current_animation == "Run")
	check("hellhound_actor_stats", dog != null and int(dog.get_meta("hp")) == 3 and float(dog.get_meta("speed")) == 3.35)
	# Muerte: Death clip, sin flip de actor (arte-b7).
	g.hit_wave_enemy(dog, dog.position + Vector3.UP * 0.6, 99, Vector3(0, 0, 1))
	check("hellhound_death_clip", ap != null and ap.current_animation == "Death" and absf(dog.rotation.x) < 0.05)
	# Fallback procedural sigue existiendo si el GLB no carga.
	var fb := Node3D.new()
	root.add_child(fb)
	g.build_dog(fb)
	check("procedural_fallback", fb.has_node("LegFL") and fb.has_node("Body/Head"))
	print("BLOQUE8 UNIFICADA6 RESULT ", "PASS" if fails.is_empty() else "FAIL " + str(fails))
	quit(0 if fails.is_empty() else 1)
