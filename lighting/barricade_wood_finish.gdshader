shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

varying vec3 board_local;
varying float endgrain;
void vertex() {
	board_local = VERTEX;
	endgrain = abs(NORMAL.x);
}
void fragment() {
	float x = board_local.x;
	float y = board_local.y;
	float bend = .012*sin(x*6.3)+.009*sin(x*13.4);
	float knot = length(vec2((x+.30)*4.6,(y-.016)*19.0));
	float rings = sin((y+bend)*88.0+x*1.85+1.7*sin(knot*3.4));
	float split_edge = max(smoothstep(.111,.140,abs(y)),smoothstep(.884,.950,abs(x)));
	float knot_shadow = .13*(1.0-smoothstep(.23,.81,knot));
	float runoff = smoothstep(.11,.84,sin(x*2.82-y*22.0)*.5+.5);
	vec3 sanded = mix(vec3(.432,.252,.154),vec3(.515,.331,.217),.50+.24*rings);
	vec3 cut = mix(vec3(.282,.171,.113),vec3(.415,.257,.157),.50+.24*rings);
	ALBEDO = mix(sanded,cut,endgrain)*(1.0-.24*split_edge-knot_shadow-.06*runoff);
	ROUGHNESS = .83+.11*split_edge;
}
