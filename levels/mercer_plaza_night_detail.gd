extends RefCounted
## Cosmetic wet-night dressing along the already-authored Mercer route.
## Holds outside space with dimensional foreground props, not new walkable edges.
const SPILL_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix, depth_draw_never;
varying vec3 wash;
void vertex() { wash = COLOR.rgb; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float horizontal = 1.0 - smoothstep(0.15, 1.0, abs(p.x));
	float long_edge = 1.0 - smoothstep(0.1, 1.0, abs(p.y));
	float fine = sin(p.x * 24.0 + p.y * 14.0) * 0.11;
	float smears = sin(p.x * 7.9 + p.y * 25.0) * 0.13;
	ALBEDO = wash;
	ALPHA = horizontal * long_edge * (0.19 + fine + smears * 0.65);
}
"""

static func build(game: Node3D) -> void:
	if game.has_node("MercerPlazaNightDetail"):
		return
	var detail := Node3D.new()
	detail.name = "MercerPlazaNightDetail"
	game.add_child(detail)
	_wet_route(detail)
	# Existing booth is solid (coverage x6.20..8.70/z55.84..58.16).
	# Keep both fire vessels fully on its roof: no new player/AI obstruction.
	var dark: Material = game.mat(Color("#2c2829"),0.81)
	var rust: Material = game.mat(Color("#784331"),0.78)
	var coal: Material = game.mat(Color("#421b18"),0.88)
	var ember: Material = game.mat(Color("#ff9b54"),0.45,0.62)
	var hot: Material = game.mat(Color("#ffcf79"),0.43,0.82)
	for i in range(2):
		var p := Vector3(6.63+float(i)*1.44,1.495,57.48)
		_drum(detail,p+Vector3.UP*0.19,0.25,0.30,0.38,rust)
		_drum(detail,p+Vector3.UP*0.32,0.27,0.27,0.05,dark)
		_drum(detail,p+Vector3.UP*0.37,0.255,0.255,0.06,dark)
		_drum(detail,p+Vector3.UP*0.40,0.224,0.224,0.015,coal)
		for k in range(3):
			var base := p+Vector3(-0.11+float(k)*0.104,0.47,0.024*float(i-k))
			var flame := _drum(detail,base,0.006,0.077,0.19+0.042*float((i+k)%3),hot if k==1 else ember)
			flame.rotate_z(0.15*float(k-1))
			flame.rotate_y(1.22*float(k))
	# Existing lighting still supplies illumination. The shader adds illustrative
	# streaks only: no extra shadow lights, particles, or reflection probes.

static func _drum(root:Node3D,p:Vector3,top:float,bottom:float,h:float,material:Material)->MeshInstance3D:
	var instance:=MeshInstance3D.new()
	var mesh:=CylinderMesh.new()
	mesh.radial_segments=8
	mesh.rings=0
	mesh.top_radius=top
	mesh.bottom_radius=bottom
	mesh.height=h
	instance.mesh=mesh
	instance.material_override=material
	instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.position=p
	root.add_child(instance)
	return instance

static func _wet_route(root:Node3D)->void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cool:=Color("#557990")
	var warm:=Color("#b27d59")
	var moss:=Color("#50877c")
	for patch in [
		[Vector3(10.44,0.011,36.24),Vector2(1.64,4.35),warm],
		[Vector3(12.15,0.011,39.71),Vector2(0.85,3.43),cool],
		[Vector3(7.55,0.012,49.44),Vector2(2.21,4.47),cool],
		[Vector3(8.03,0.013,54.01),Vector2(1.55,3.79),warm],
		[Vector3(-8.82,0.013,54.21),Vector2(1.48,3.39),moss],
		[Vector3(2.69,0.013,58.21),Vector2(0.93,2.72),warm]
	]:
		var center:Vector3=patch[0]
		var half:Vector2=patch[1]*0.5
		for uv in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
			st.set_uv(uv)
			st.set_color(patch[2])
			st.add_vertex(center+Vector3((uv.x*2.0-1.0)*half.x,0,(uv.y*2.0-1.0)*half.y))
	var shader:=Shader.new()
	shader.code=SPILL_SHADER
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	st.set_material(mat)
	var view:=MeshInstance3D.new()
	view.name="WetRouteStreaks"
	view.mesh=st.commit()
	view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(view)
