class_name CompanionVisual
extends Node3D

## Companion Minimarket PRUEBA — Arte/Mundo.
## Reusa Operator aprobado vía spawn oficial (1.63 m, mismo lobby/juego).
## Si falla: placeholder VISIBLE etiquetado, nunca fallback silencioso.

const CharactersScript := preload("res://characters/angelo/angelo_characters.gd")
const TARGET_HEIGHT := 1.63

var using_placeholder: bool = false
var operator_id: String = "operator_sand"


func _ready() -> void:
	var body: Node3D = CharactersScript.spawn(operator_id)
	if body != null:
		add_child(body)
		using_placeholder = false
		return
	# Placeholder visible PRUEBA: cápsula 1.63 m + etiqueta pequeña.
	using_placeholder = true
	push_warning("COMPANION PRUEBA: Operator no disponible, placeholder visible")
	var mesh_instance := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.height = TARGET_HEIGHT
	capsule.radius = 0.28
	mesh_instance.mesh = capsule
	mesh_instance.position.y = TARGET_HEIGHT * 0.5
	add_child(mesh_instance)
	var label := Label3D.new()
	label.text = "COMPANION PRUEBA"
	label.font_size = 48
	label.pixel_size = 0.004
	label.position.y = TARGET_HEIGHT + 0.25
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)
