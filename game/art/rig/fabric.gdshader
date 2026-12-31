shader_type canvas_item;

// Work in the garment's local colours, before the person's shade or a crossfade.
// The red jacket and blue coat each have a separate range of cloth colours.
// Bone, bare hands and leather fall outside that range.
uniform vec4 fabric : source_color;
uniform vec4 trim : source_color;
uniform bool cool;
uniform float lift = 1.6;
uniform float rim = 1.0;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float value = max(max(tex.r, tex.b), tex.g);
	float warmth = (tex.r - tex.b) / max(value, 0.01);
	float saturation = cool ? -warmth : warmth;
	float mask = smoothstep(cool ? 0.04 : 0.22, cool ? 0.14 : 0.33, saturation);
	float weave = smoothstep(cool ? 0.15 : 0.36, cool ? 0.25 : 0.48, saturation);
	vec3 dye = mix(trim.rgb, fabric.rgb, weave) * value / (cool ? 0.4 : 0.48);
	COLOR = tint * vec4(mix(tex.rgb, dye, mask), tex.a);
}

// Match the light response of creature.gdshader, including the torch rim.
void light() {
	float facing = max(dot(NORMAL, LIGHT_DIRECTION), 0.0);
	float edge = smoothstep(0.25, 0.85, 1.0 - NORMAL.z) * facing;
	float help = LIGHT_IS_DIRECTIONAL ? 0.15 : 1.0;
	float dark = 1.0 - 0.55 * max(COLOR.r, max(COLOR.g, COLOR.b));
	vec3 lit = COLOR.rgb * (facing * mix(1.0, lift, dark * help) + edge * rim * help);
	LIGHT = vec4(lit * LIGHT_COLOR.rgb * LIGHT_ENERGY, LIGHT_COLOR.a * COLOR.a);
}
