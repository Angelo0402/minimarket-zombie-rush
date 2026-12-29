extends Node3D
## Shape grammar PRUEBA (Muse lane ciudad/assets): cajas -> edificios noche.
## NO integrado: activar = instanciar este nodo. Dot lane intacto.
## Seed determinista: misma seed = misma ciudad (co-op seguro, solo host genera).
## LOD: LOD0 detalle cerca, LOD1 silueta+ventanas instanciadas lejos.
## Presupuesto Galaxy 60fps: ventanas MultiMesh (1 draw), cuerpo 1 mesh/edificio.

@export var city_seed: int = 42
@export var blocks: int = 4
@export var per_block: int = 6

func generate() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = city_seed
	var out: Array = []
	for b in blocks:
		for i in per_block:
			var gx := float(b % 2) * 60.0 + float(i % 3) * 18.0
			var gz := float(b / 2) * 60.0 + float(i / 3) * 24.0
			var w: float = [10.0, 12.0, 14.0][rng.randi_range(0, 2)]
			var d: float = [10.0, 12.0][rng.randi_range(0, 1)]
			var floors := rng.randi_range(2, 7)
			out.append({
				"pos": Vector3(gx, 0, gz), "size": Vector3(w, floors * 3.1, d),
				"floors": floors, "facade": rng.randi_range(0, 5),
				"shop": rng.randf() < 0.55, "roof_ac": rng.randi_range(0, 3),
				"lit_ratio": 0.38,  # ventanas encendidas noche
			})
	return out

func build() -> void:
	for spec in generate():
		var body := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = spec.size
		body.mesh = box
		body.position = spec.pos + Vector3(0, spec.size.y * 0.5, 0)
		add_child(body)
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = spec.size
		col.shape = shape
		col.position = body.position
		var area := StaticBody3D.new()
		area.add_child(col)
		add_child(area)
		# TODO PRUEBA en PC: fachada/ventanas MultiMesh, tienda planta baja,
		# techo+AC, letrero pequeño sin letras grandes, LOD por distancia.
