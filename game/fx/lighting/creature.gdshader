shader_type canvas_item;
// People and infected catch more light than the ground they stand on, most of all on edges that
// face the lamp. Seen from above, they would otherwise be dark lumps on a bright pavement.

uniform float lift = 1.6;
uniform float rim = 1.0;

void light() {
	float facing = max(dot(NORMAL, LIGHT_DIRECTION), 0.0);
	float edge = smoothstep(0.25, 0.85, 1.0 - NORMAL.z) * facing;
	// White does not get whiter, so the brightest cloth keeps its drawing.
	// The sky lights the ambient too, so it needs less help than a lamp.
	float help = LIGHT_IS_DIRECTIONAL ? 0.15 : 1.0;
	float dark = 1.0 - 0.55 * max(COLOR.r, max(COLOR.g, COLOR.b));
	vec3 lit = COLOR.rgb * (facing * mix(1.0, lift, dark * help) + edge * rim * help);
	LIGHT = vec4(lit * LIGHT_COLOR.rgb * LIGHT_ENERGY, LIGHT_COLOR.a * COLOR.a);
}
