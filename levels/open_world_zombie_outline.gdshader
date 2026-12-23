shader_type spatial;
// A thin depth-tested inverted hull. No x-ray and no extra dynamic lights.
render_mode unshaded, cull_front, depth_draw_opaque, shadows_disabled;
uniform vec4 outline_color : source_color = vec4(0.80,0.64,0.39,1.0);
uniform float outline_width : hint_range(0.005,0.05) = 0.018;
void vertex() {
	VERTEX += NORMAL * outline_width;
}
void fragment() {
	ALBEDO = outline_color.rgb;
}
