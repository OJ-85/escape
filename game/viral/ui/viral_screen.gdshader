shader_type canvas_item;
render_mode unshaded, blend_disabled;
// The look of each state of the infection. Every uniform runs from 0 to 1.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float veins = 0.0;
uniform float pallor = 0.0;
uniform float lift = 0.0;
uniform float glare = 0.0;
uniform float closing = 0.0;
uniform float seconds = 0.0;

const vec3 BONE = vec3(0.86, 0.84, 0.74);

float hash(vec2 at) {
	vec3 p = fract(vec3(at.xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 f = fract(at);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

// Thin lines where the noise passes its middle, bent by a second noise.
float threads(vec2 at, float width) {
	vec2 bent = at + (vec2(noise(at * 1.7), noise(at * 1.7 + 41.0)) - 0.5) * 1.4;
	float ridge = abs(noise(bent) - 0.5);
	return 1.0 - smoothstep(0.0, width, ridge);
}

void fragment() {
	float ratio = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 centred = (SCREEN_UV - 0.5) * vec2(ratio, 1.0);
	float out_from_middle = length((SCREEN_UV - 0.5) * vec2(1.0, 0.9)) * 2.0;
	float beat = 0.5 + 0.5 * sin(seconds * 2.1);

	vec3 colour = texture(screen, SCREEN_UV).rgb;
	float light = dot(colour, vec3(0.299, 0.587, 0.114));
	// Dark parts gain the most, as if the eyes had opened further.
	colour += colour * lift * 1.4 * (1.0 - smoothstep(0.0, 0.5, light));
	vec3 pale = light * BONE * 1.12;
	colour = mix(colour, pale, pallor * mix(0.45, 0.95, smoothstep(0.2, 1.0, out_from_middle)));
	colour = mix(colour, vec3(1.0, 0.98, 0.9), glare * smoothstep(0.12, 0.75, light) * 0.62);

	float start = mix(1.05, 0.5, veins) - beat * 0.04 * veins;
	float reach = smoothstep(start, start + 0.5, out_from_middle);
	float lines = max(threads(centred * 5.0, 0.035), threads(centred * 11.0 + 7.0, 0.05) * 0.6);
	colour = mix(colour, BONE * (0.55 + 0.15 * beat), lines * reach * veins * 0.75);

	float edge = smoothstep(1.25 - closing * 0.75, 1.55 - closing * 0.4, out_from_middle);
	colour = mix(colour, BONE * 0.62, edge * closing);
	COLOR = vec4(colour, 1.0);
}
