extends SceneTree
## Smoke asiento 3/6 MULTIMESH: conteo instancias/draws, 1 draw por tipo,
## colores por instancia, cero luces, cero colision, determinista.
## Nota: el RS dummy headless no devuelve el buffer MultiMesh
## (get_instance_* lee ceros, verificado); variedad/radio se leen de las
## metas que build() calcula desde los datos fuente antes de subirlos.
## Correr: godot --headless --path . --script tests/city_multimesh_props_smoke.gd

const CityProps := preload("res://levels/city_multimesh_props.gd")

var failures: Array[String] = []


func check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


func _init() -> void:
	var host := Node3D.new()
	root.add_child(host)
	var city := CityProps.build(host)
	var c: Dictionary = CityProps.counts(city)
	print("COUNTS ", c)

	check(c["buildings"] >= 150, "pocos edificios: %s" % c["buildings"])
	check(c["windows"] >= 2000, "pocas ventanas: %s" % c["windows"])
	check(c["poles"] >= 80, "pocos postes: %s" % c["poles"])
	check(c["cars"] >= 60, "pocos carros: %s" % c["cars"])
	check(c["draw_calls"] == 4, "draws debe ser 4 (1 por tipo), es %s" % c["draw_calls"])
	check(city.get_child_count() == 4, "hijos=%s" % city.get_child_count())

	for child in city.get_children():
		check(child is MultiMeshInstance3D, "hijo no MultiMesh: %s" % child.name)
		if child is MultiMeshInstance3D:
			var mmi := child as MultiMeshInstance3D
			check(mmi.multimesh.use_colors, "%s sin use_colors" % child.name)
			check(mmi.multimesh.mesh.get_surface_count() == 1, "%s >1 superficie" % child.name)
			check(mmi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s con sombra" % child.name)
			check(int(mmi.get_meta("color_variety")) >= 3,
				"%s colores=%s" % [child.name, mmi.get_meta("color_variety")])
	check(city.find_children("*", "Light3D", true, false).is_empty(), "luz nueva colada")
	check(city.find_children("*", "CollisionObject3D", true, false).is_empty(), "colision colada")

	# Nada dentro de la zona jugable (anillo exterior solamente).
	var mm_b := city.get_node("MM_buildings") as MultiMeshInstance3D
	check(float(mm_b.get_meta("min_radius")) >= CityProps.INNER_RADIUS - 12.0,
		"edificio dentro de zona jugable, min_radius=%s" % mm_b.get_meta("min_radius"))

	# Determinista: mismo seed, mismo conteo.
	var host2 := Node3D.new()
	root.add_child(host2)
	var again: Dictionary = CityProps.counts(CityProps.build(host2))
	check(again == c, "no determinista: %s vs %s" % [again, c])

	if failures.is_empty():
		print("PASS city_multimesh_props instancias=%s draws=%s (1/tipo) luces=0 colision=0" % [c["total_instances"], c["draw_calls"]])
		quit(0)
	else:
		for f in failures:
			printerr("FAIL ", f)
		quit(1)
