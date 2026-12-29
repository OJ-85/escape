shader_type canvas_item;

uniform float seconds = 0.0;
uniform float aspect = 1.7778;
uniform vec3 sky : source_color = vec3(0.02, 0.025, 0.035);
uniform vec3 glow : source_color = vec3(0.1, 0.07, 0.04);
uniform float fire = 0.0;
uniform float falling = 0.0;
// Lower behind the summary, which stands in the middle.
uniform float brightness = 1.0;

const float HORIZON = 0.62;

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

// How high the roofs and trees of a town stand above the horizon.
float skyline(float x, float layer) {
	float column = floor(x * 16.0 + layer * 7.0);
	float inside = fract(x * 16.0 + layer * 7.0);
	float height = 0.012 + 0.05 * hash(vec2(column, layer));
	// Every third house has a gable.
	height += step(0.66, hash(vec2(column, layer + 3.0))) * 0.022 * (1.0 - abs(inside * 2.0 - 1.0));
	return max(height, 0.05 * fog(vec2(x * 9.0, layer * 5.0)));
}

void fragment() {
	vec2 p = vec2(UV.x * aspect, UV.y);
	float smoke = fog(vec2(p.x * 1.8 - seconds * 0.02, p.y * 3.2 + seconds * 0.03 * fire));
	float near = exp(-pow((p.y - HORIZON) * mix(3.6, 2.4, fire), 2.0));
	vec3 colour = sky * (0.75 + 0.5 * smoke) + glow * near * (0.45 + 0.9 * smoke);
	// The seats of the fire flicker behind the roofs.
	float seat = pow(noise(vec2(p.x * 3.0, seconds * 0.25)), 2.0);
	colour += fire * vec3(1.0, 0.42, 0.12) * seat * exp(-abs(p.y - HORIZON) * 11.0) * 0.9;
	float far = step(HORIZON - skyline(p.x, 1.0), p.y);
	colour = mix(colour, sky * 0.55 + glow * 0.16, far);
	float close = step(HORIZON + 0.055 - 1.3 * skyline(p.x * 0.7, 2.0), p.y);
	colour = mix(colour, sky * 0.28, close);
	// Ash or snow, in three depths.
	for (int i = 0; i < 3; i++) {
		float depth = 22.0 + float(i) * 16.0;
		vec2 q = vec2(p.x + 0.03 * sin(seconds * 0.4 + p.y * 5.0), p.y - seconds * (0.05 - 0.01 * float(i))) * depth;
		vec2 cell = floor(q);
		vec2 centre = 0.25 + 0.5 * vec2(hash(cell), hash(cell + 9.0));
		float flake = smoothstep(0.1, 0.03, length(fract(q) - centre)) * step(0.72, hash(cell + 3.0));
		colour += falling * flake * mix(vec3(0.42), vec3(0.9, 0.5, 0.2), fire * 0.6) * 0.6;
	}
	// Text stands below, so it stays dark there.
	colour *= mix(1.0, 0.35, smoothstep(HORIZON + 0.02, 0.85, p.y));
	COLOR = vec4(colour * brightness, 1.0);
}
