shader_type spatial;
// A thin depth-tested inverted hull. No x-ray and no extra dynamic lights.
render_mode cull_front, depth_draw_opaque, shadows_disabled;
uniform vec4 outline_color : source_color = vec4(0.53,0.52,0.49,1.0);
uniform float outline_width : hint_range(0.001,0.018) = 0.0055;
void vertex() {
	VERTEX += NORMAL * outline_width;
}
void fragment() {
	// Back-facing hull normals would darken the contour under side lights.
	NORMAL = -NORMAL;
	ALBEDO = outline_color.rgb;
	ROUGHNESS = 0.90;
	SPECULAR = 0.20;
}
