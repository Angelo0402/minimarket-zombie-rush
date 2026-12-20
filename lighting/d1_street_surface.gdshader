shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 pavement_color : source_color = vec4(0.192,0.224,0.318,1.0);
uniform float base_roughness = .68;
uniform bool is_sidewalk = false;
varying vec3 world_pos;
varying float faces_up;
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	faces_up = step(.90,(MODEL_NORMAL_MATRIX * NORMAL).y);
}
void fragment() {
	vec2 p = world_pos.xz;
	// World-anchored aggregate, naturally faded as it becomes subpixel.
	vec2 cells = floor(p * 19.0);
	float grain = fract((cells.x*.83+cells.y*.19)*(cells.y*.63-cells.x*.41));
	float grain_vis = 1.0-smoothstep(.14,.38,length(fwidth(p)));
	float fold = sin(p.x*1.62+p.y*.53)*cos(p.y*1.08-p.x*.39);
	float swath = smoothstep(-.60,.64,fold);
	// Existing concrete lays at the Market edge near z=11.77. Thin bands
	// are material dampness only: no overlay, displaced cracks or new light.
	float puddle_side = (1.0-smoothstep(.11,.90,abs(p.y-11.74)))*smoothstep(.12,.64,fold);
	vec2 grid = abs(fract(vec2(p.x*.80,(p.y-9.03)*.74)+.5)-.5);
	float seam_distance = min(grid.x,grid.y);
	float seam = (1.0-smoothstep(.012,.028+max(fwidth(seam_distance),.002),seam_distance));
	float trace = abs(fract(p.x*.29+p.y*.18+.09*fold+.50)-.50);
	float crack = (1.0-smoothstep(.006,.019+max(fwidth(trace),.002),trace))
		*smoothstep(.41,.81,fold)*grain_vis;
	float age = mix(.94,1.045,swath)+(grain-.5)*.049*grain_vis;
	float weather = age*(1.0-.13*crack-.13*puddle_side);
	if (is_sidewalk) {
		weather = age*(1.0-.21*seam-.052*crack-.098*puddle_side);
	}
	ALBEDO = pavement_color.rgb * mix(1.0,weather,faces_up);
	ROUGHNESS = clamp(base_roughness+faces_up*(.065*(swath-.5)-.10*puddle_side),.36,.95);
}
