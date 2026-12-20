extends Control
## Rooftop boss uses the approved brute's existing pose, wind-up and recovery.
## The render and gameplay use the same radius and one fixed center per wind-up.
const HP := 16
const SCALE := 1.93
const TRIGGER_REACH := 1.92
const RADIUS := 2.65
const DAMAGE := 27
const SAFE_CENTER := Vector3(0, 0, 8.72)

var hp := 0
var marker: MeshInstance3D
var center := Vector3.ZERO

func setup(game: Node3D) -> void:
	name = "RoofBossHealth"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.ui.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)
	marker = MeshInstance3D.new()
	marker.name = "RoofBossDanger"
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mesh := ImmediateMesh.new()
	var fill := color_material(Color(0.96, 0.025, 0.10, 0.21))
	var line := color_material(Color("#ff2345"))
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,fill)
	for i in 64:
		mesh.surface_add_vertex(Vector3.ZERO)
		mesh.surface_add_vertex(point((i+1)*TAU/64.0,RADIUS))
		mesh.surface_add_vertex(point(i*TAU/64.0,RADIUS))
	mesh.surface_end()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,line)
	for i in 65:
		var angle := i*TAU/64.0
		mesh.surface_add_vertex(point(angle,RADIUS))
		mesh.surface_add_vertex(point(angle,RADIUS-0.09))
	mesh.surface_end()
	marker.mesh = mesh
	game.add_child(marker)
	marker.hide()
	hide()

func point(angle: float, radius: float) -> Vector3:
	return Vector3(cos(angle)*radius,0,sin(angle)*radius)

func color_material(tint: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = tint
	if tint.a<1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mat

func set_hp(value: int) -> void:
	hp = clampi(value,0,HP)
	visible = hp>0
	if hp==0:
		marker.hide()
	queue_redraw()

func begin(at: Vector3) -> void:
	center = at
	marker.position = Vector3(at.x,0.049,at.z)
	marker.show()

func impact_would_hit(at: Vector3) -> bool:
	return marker.visible and Vector2(at.x-center.x,at.z-center.z).length_squared()<=RADIUS*RADIUS

func finish() -> void:
	marker.hide()

func _draw() -> void:
	if hp<=0:
		return
	var start := Vector2(roundf(size.x*0.5)-172.0,120)
	draw_rect(Rect2(start-Vector2(3,3),Vector2(350,22)),Color("#111321"))
	draw_rect(Rect2(start,Vector2(344,16)),Color("#fff2ef"),false,2,false)
	var inside := Rect2(start+Vector2(2,2),Vector2(340,12))
	draw_rect(inside,Color("#542537"))
	inside.size.x=floorf(340.0*float(hp)/HP)
	draw_rect(inside,Color("#ff3850"))
	draw_rect(Rect2(inside.position,Vector2(inside.size.x,3)),Color("#ffa49d"))
