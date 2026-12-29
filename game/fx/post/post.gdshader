shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Everything done to the finished picture, in one pass: grade, vignette, hurt pulse, grain.

#include "res://game/fx/post/brightness.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;
uniform float exposure = 1.0;
uniform float contrast = 1.0;
uniform float saturation = 1.0;
uniform vec3 shadows = vec3(1.0);
uniform vec3 highlights = vec3(1.0);
uniform float vignette = 0.0;
uniform float grain = 0.0;
uniform float grain_seed = 0.0;
uniform float hurt = 0.0;

float hash(vec2 at) {
	vec3 p = fract(vec3(at.xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

void fragment() {
	vec3 colour = texture(screen, SCREEN_UV).rgb * exposure;
	float light = dot(colour, vec3(0.299, 0.587, 0.114));
	colour = mix(vec3(light), colour, saturation);
	colour *= mix(shadows, highlights, smoothstep(0.0, 0.7, light));
	// The pivot is low, because most of the game is dark.
	colour = max((colour - 0.18) * contrast + 0.18, 0.0);

	vec2 centred = (SCREEN_UV - 0.5) * vec2(1.0, 0.86);
	float edge = smoothstep(0.28, 0.78, length(centred));
	colour *= 1.0 - edge * vignette;
	colour = mix(colour, vec3(0.32, 0.02, 0.015), hurt * smoothstep(0.18, 0.62, length(centred)));

	// Film grain is strongest in the mid-tones and leaves black alone.
	vec2 cell = floor(FRAGCOORD.xy / 1.5);
	float noise = hash(cell + grain_seed * 17.0) + hash(cell * 1.7 + grain_seed * 31.0) - 1.0;
	colour += noise * grain * (0.25 + smoothstep(0.0, 0.4, light) * 0.75);
	COLOR = vec4(brightened(colour), 1.0);
}
