shader_type canvas_item;
render_mode unshaded;
// The look of a picture in the photo mode, over everything that the game has drawn.

uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform float light = 1.0;
uniform float colour = 1.0;
uniform float contrast = 1.0;
uniform vec3 tint = vec3(1.0);
uniform float grain = 0.0;
uniform float edges = 0.0;
// 0 is none, 1 are bars above and below, 2 is a white border.
uniform int frame = 0;
uniform float ratio = 1.778;

const vec3 LUMA = vec3(0.299, 0.587, 0.114);
const vec3 PAPER = vec3(0.93, 0.915, 0.87);
const float WIDE = 2.39;
const float BORDER = 0.035;

float noise(vec2 at) {
	return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec3 seen = texture(screen, SCREEN_UV).rgb * light;
	seen = mix(vec3(dot(seen, LUMA)), seen, colour) * tint;
	seen = (seen - 0.18) * contrast + 0.18;
	seen += (noise(floor(FRAGCOORD.xy / 2.0)) - 0.5) * grain;
	vec2 out_from_middle = (UV - 0.5) * 2.0;
	seen *= 1.0 - edges * smoothstep(0.45, 1.5, length(out_from_middle));
	if (frame == 1 && abs(out_from_middle.y) > ratio / WIDE) {
		seen = vec3(0.0);
	}
	if (frame == 2) {
		vec2 from_edge = min(UV, 1.0 - UV) * vec2(ratio, 1.0);
		if (min(from_edge.x, from_edge.y) < BORDER) {
			seen = PAPER;
		}
	}
	COLOR = vec4(max(seen, 0.0), 1.0);
}
