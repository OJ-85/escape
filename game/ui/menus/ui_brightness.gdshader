shader_type canvas_item;
render_mode unshaded;
// Three figures seen from above, each a little brighter than the last, on the dark of a night.

#include "res://game/fx/post/brightness.gdshaderinc"

const float ASPECT = 2.4;
const vec3 GROUND = vec3(0.012, 0.014, 0.018);
const vec3 SKIN = vec3(0.92, 0.97, 1.0);

float oval(vec2 at, vec2 middle, vec2 size) {
	return 1.0 - smoothstep(0.92, 1.05, length((at - middle) / size));
}

float figure(vec2 at) {
	float body = oval(at, vec2(0.0, 0.04), vec2(0.24, 0.11));
	float arms = max(
		oval(at, vec2(-0.19, 0.17), vec2(0.045, 0.16)), oval(at, vec2(0.18, 0.15), vec2(0.045, 0.14))
	);
	return max(max(body, arms) * 0.8, oval(at, vec2(0.0, 0.05), vec2(0.1, 0.12)));
}

void fragment() {
	vec2 at = vec2(UV.x * ASPECT, UV.y);
	vec3 colour = GROUND;
	colour += SKIN * 0.02 * figure(at - vec2(0.45, 0.45));
	colour += SKIN * 0.06 * figure(at - vec2(1.2, 0.45));
	colour += SKIN * 0.2 * figure(at - vec2(1.95, 0.45));
	COLOR = vec4(brightened(colour), 1.0);
}
