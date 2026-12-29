shader_type canvas_item;

uniform float seconds = 0.0;
uniform float aspect = 1.7778;
// Hides banding. Screenshots turn it off, because noise makes huge files.
uniform float grain = 0.008;
// 1 is the full view. Lower values keep text readable on top of it.
uniform float brightness = 1.0;

const vec3 NIGHT = vec3(0.012, 0.016, 0.022);
const vec3 GLOW = vec3(0.20, 0.125, 0.055);
const vec3 BEAM = vec3(0.62, 0.66, 0.60);
const float WALL_TOP = 0.70;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fog(vec2 p) {
	float sum = 0.0;
	float share = 0.5;
	for (int i = 0; i < 4; i++) {
		sum += noise(p) * share;
		p = p * 2.03 + 17.0;
		share *= 0.5;
	}
	return sum;
}

// A cone of light from a lamp, swinging slowly.
float beam(vec2 p, vec2 lamp, float middle, float swing, float speed) {
	vec2 d = p - lamp;
	float angle = atan(d.x, -d.y) - (middle + sin(seconds * speed) * swing);
	float reach = length(d);
	float cone = exp(-angle * angle * 260.0) + 0.35 * exp(-angle * angle * 40.0);
	return cone * exp(-reach * 1.5) * smoothstep(0.0, 0.03, reach);
}

// 1 inside the silhouette of the wall and its towers.
float wall(vec2 p) {
	float inside = step(WALL_TOP, p.y);
	float panel = abs(fract(p.x * 9.0) - 0.5);
	inside = max(inside, step(0.488, panel) * step(WALL_TOP - 0.022, p.y));
	float wire = WALL_TOP - 0.018 + 0.003 * sin(p.x * 210.0);
	inside = max(inside, 0.6 * step(abs(p.y - wire), 0.0012));
	for (int i = 0; i < 2; i++) {
		float x = i == 0 ? 0.92 : 1.52;
		float off = abs(p.x - x);
		inside = max(inside, step(off, 0.034) * step(WALL_TOP - 0.135, p.y) * step(p.y, WALL_TOP - 0.085));
		inside = max(inside, step(off, 0.044) * step(WALL_TOP - 0.146, p.y) * step(p.y, WALL_TOP - 0.135));
		inside = max(inside, step(abs(off - 0.024), 0.0035) * step(WALL_TOP - 0.09, p.y));
	}
	return inside;
}

void fragment() {
	vec2 p = vec2(UV.x * aspect, UV.y);
	float haze = fog(vec2(p.x * 2.2 - seconds * 0.02, p.y * 4.5));
	float horizon = exp(-pow((p.y - WALL_TOP - 0.02) * 4.2, 2.0));
	vec3 colour = NIGHT + GLOW * horizon * (0.35 + 0.75 * haze) * smoothstep(0.2, 1.7, p.x);
	float light = beam(p, vec2(0.92, WALL_TOP - 0.115), 0.55, 0.45, 0.11);
	light += beam(p, vec2(1.52, WALL_TOP - 0.115), -0.35, 0.5, 0.083);
	colour = mix(colour, NIGHT * 0.55, wall(p));
	colour += BEAM * light * (0.25 + 0.75 * haze);
	for (int i = 0; i < 2; i++) {
		float lamp = length(p - vec2(i == 0 ? 0.92 : 1.52, WALL_TOP - 0.115));
		colour += BEAM * 0.9 * exp(-lamp * 130.0);
	}
	float ground = fog(vec2(p.x * 1.6 + seconds * 0.035, p.y * 6.0 - seconds * 0.01));
	colour += vec3(0.05, 0.055, 0.055) * ground * smoothstep(WALL_TOP - 0.06, 1.0, p.y);
	// Text stands on the left, so it stays dark there..
	colour *= mix(0.55, 1.0, smoothstep(0.15, 0.9, p.x));
	colour *= brightness;
	colour += (hash(floor(FRAGCOORD.xy)) - 0.5) * grain;
	COLOR = vec4(colour, 1.0);
}
