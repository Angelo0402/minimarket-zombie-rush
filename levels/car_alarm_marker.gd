extends RefCounted

static func build(game:Node, car:Node3D)->MeshInstance3D:
	var pod:Material=game.mat(Color("#343642"),0.61,0.12)
	game.box(car,Vector3(0,1.340,0.38),Vector3(0.43,0.055,0.21),pod)
	var lamp:MeshInstance3D=game.box(car,Vector3(0,1.399,0.38),Vector3(0.34,0.097,0.16),game.mat(Color("#ffd16b"),0.51,0.66))
	lamp.name="AlarmStatusMarker"
	lamp.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp.set_meta("status","ready")
	return lamp

static func show_status(marker:MeshInstance3D,active:bool,ready:bool)->void:
	var state: String="active" if active else "ready" if ready else "cooldown"
	if marker.get_meta("status","")==state:
		return
	marker.set_meta("status",state)
	var glass:=marker.material_override as StandardMaterial3D
	var tint:=Color("#ff564c") if active else Color("#ffd16b") if ready else Color("#777b81")
	glass.albedo_color=tint
	glass.emission=tint
	glass.emission_energy_multiplier=0.92 if active else 0.66 if ready else 0.12
