shader_type spatial;
render_mode blend_mix, cull_disabled, unshaded, shadows_disabled;

void fragment() {
	vec2 p = UV * 2.0 - vec2(1.0);
	vec2 q = vec2(p.x*.96+p.y*.13,p.y);
	float central = length(q);
	float shoulder = length((q - vec2(.23,-.10))*vec2(1.13,.91));
	float edge = min(central,shoulder+.16);
	float fleck = sin(15.0*p.x+7.0*p.y)*cos(13.0*p.y);
	float fill = 1.0-smoothstep(.52,.75,edge+.035*fleck);
	// Existing slot vertex alpha supplies the entire hold/fade lifecycle.
	ALBEDO = COLOR.rgb * mix(.68,.92,1.0-smoothstep(.37,.73,edge));
	ALPHA = COLOR.a * fill * (.85+.12*fleck);
}
