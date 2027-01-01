shader_type canvas_item;
render_mode unshaded, blend_disabled;
// The look of each state of the infection. Every uniform runs from 0 to 1.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float veins = 0.0;
uniform float pallor = 0.0;
uniform float lift = 0.0;
uniform float glare = 0.0;
uniform float closing = 0.0;
uniform float phase = 0.0;
uniform float pulse = 0.0;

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

// One branching vessel per section of the border. Distance is in screen heights.
// The stem stays anchored while new length appears at the tip.
float vessel(float edge, float along, float seed, float beat) {
	float tile = floor(along * 5.0);
	float root = hash(vec2(tile, seed));
	float length = (.045 + .155 * veins) * (.31 + .69 * root);
	float growth = (1.0 + .045 * beat) * length;
	float t = edge / growth;
	float x = (fract(along * 5.0) - .32 - .36 * hash(vec2(seed, tile))) * .2;
	float offset = seed + tile * 37.0;
	x += (noise(vec2(edge * 23.0, offset)) - .5) * .047;
	x += (noise(vec2(edge * 104.0, offset)) - .5) * .009;
	x += (root - .5) * edge * .28;
	float radius = (.0008 + .0034 * veins) * (1.0 - smoothstep(.0, 1.0, t));
	radius *= (.64 + .5 * root) * (1.0 + .2 * beat);
	float trunk = abs(x) - radius;
	float side = mix(-1., 1., step(.5, hash(vec2(offset, 11.0))));
	float fork = (edge - length * .31);
	float twig = (edge - length * .57);
	float branch = abs(x - side * fork * .53) - radius * .62;
	float spur = abs(x + side * twig * .71) - radius * .5;
	float d = min(trunk, min(max(-fork, branch), max(-twig, spur)));
	return (1.0 - smoothstep(-.0008, .0011, d)) * (1.0 - smoothstep(.73, 1.0, t));
}

void fragment() {
	vec2 rim = min(SCREEN_UV, 1.0 - SCREEN_UV);
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float edge = min(rim.x * aspect, rim.y);
	float periphery = 1.0 - smoothstep(.02, .29, edge);
	float beat = 1.0 - smoothstep(.0, .13, abs(phase - .18));
	beat += .52 * (1.0 - smoothstep(.0, .16, abs(phase - .44)));
	beat *= pulse;

	vec3 colour = texture(screen, SCREEN_UV).rgb;
	float light = dot(colour, vec3(.299, .587, .114));
	colour += colour * lift * 1.4 * (1.0 - smoothstep(.0, .5, light));
	// Preserve the night vision gain through the last stage of pallor.
	float lifted = dot(colour, vec3(.299, .587, .114));
	colour = mix(colour, lifted * BONE * 1.18, pallor * mix(.65, 1.0, periphery));
	colour = mix(colour, vec3(1., .98, .9), glare * smoothstep(.12, .75, light) * .46);
	if (veins > .001 && edge < .29) {
		float stem = vessel(rim.x * aspect, SCREEN_UV.y, mix(28., 81., step(.5, SCREEN_UV.x)), beat);
		float crown = vessel(rim.y, SCREEN_UV.x * aspect, mix(213., 7., step(.5, SCREEN_UV.y)), beat);
		float threads = max(stem, crown);
		float depth = smoothstep(.0, .13, edge);
		vec3 bruise = vec3(.23, .102, .11);
		float band = 1.0 - smoothstep(.0, .08 + .15 * closing, edge);
		colour = mix(colour, bruise * (.45 + light), band * (.25 * veins + .4 * closing + .08 * beat * veins));
		colour = mix(colour, mix(bruise, BONE, .36 + .31 * closing + .21 * depth + .12 * beat),
			threads * smoothstep(.0, .22, veins) * (.48 + .45 * veins));
	}
	COLOR = vec4(colour, 1.0);
}
