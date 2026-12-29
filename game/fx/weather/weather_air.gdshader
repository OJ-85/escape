shader_type canvas_item;
// Rain, fog and ash above the people. It takes light, so a lamp shows the rain around it.

#include "res://game/fx/weather/weather_common.gdshaderinc"

// How much brighter lamps and torches make the air than the ground.
uniform float glow = 1.0;
// For slow computers: one layer of drops and flakes instead of two.
uniform bool is_plain = false;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy / per_metre;
}

// Rings where drops land. Each cell has one drop after the other, each at a new place.
float splashes(vec2 at, float size, float amount) {
	vec2 cell = floor(at / size);
	float turn = seconds * 2.6 + hash(cell) * 17.0;
	float drop = floor(turn);
	float age = turn - drop;
	vec2 key = cell + mod(drop, 61.0) * vec2(7.0, 13.0);
	vec2 middle = (cell + 0.25 + 0.5 * hash2(key)) * size;
	float away = length(at - middle);
	float ring = smoothstep(0.028, 0.0, abs(away - age * 0.13));
	return ring * (1.0 - age) * step(hash(key + 5.0), amount);
}

// Streaks along the wind. From above, the wind is all one sees of the way they fall.
float streaks(vec2 at, vec2 wind, float lane, float speed, float amount) {
	vec2 q = vec2(dot(at, wind), dot(at, vec2(-wind.y, wind.x)));
	float row = floor(q.y / lane);
	float along = q.x / 3.0 - seconds * speed * (0.85 + 0.3 * hash(vec2(row, 3.0))) + hash(vec2(row, 9.0));
	vec2 key = vec2(row, mod(floor(along), 97.0));
	float head = fract(along);
	float side = abs(fract(q.y / lane) - 0.2 - 0.6 * hash(key)) * lane;
	float line = smoothstep(0.034, 0.008, side);
	float body = smoothstep(0.62, 0.92, head) * (1.0 - smoothstep(0.92, 0.94, head));
	return line * body * step(hash(key + 2.0), amount);
}

float flakes(vec2 at, float size, float fall, float amount) {
	vec2 q = at + vec2(seconds * fall, seconds * fall * 0.45);
	q.y += 0.18 * sin(seconds * 0.7 + q.x * 0.9);
	vec2 cell = floor(q / size);
	vec2 middle = (cell + 0.2 + 0.6 * hash2(cell)) * size;
	float wide = 0.025 + 0.045 * hash(cell + 4.0);
	return smoothstep(wide, wide * 0.4, length(q - middle)) * step(hash(cell + 8.0), amount);
}

void fragment() {
	float outside = open_sky(world);
	vec4 air = vec4(0.0);
	if (fog > 0.0) {
		vec2 drift = vec2(seconds * 0.12, seconds * 0.05);
		float low = texture(noise, (world + drift * 2.0) / 47.0).r;
		float high = texture(noise, (world.yx - drift * 3.0) / 19.0 + 0.41).r;
		float bank = smoothstep(0.62 - 0.55 * fog, 1.25 - 0.45 * fog, low * 0.65 + high * 0.55);
		air = over(air, vec3(0.60, 0.64, 0.66), bank * fog * 0.62 * mix(0.2, 1.0, outside));
	}
	if (ash > 0.0) {
		float haze = texture(noise, (world + seconds * 0.2) / 53.0).r;
		air = over(air, vec3(0.44, 0.40, 0.36), ash * (0.06 + 0.16 * haze) * outside);
		float near = flakes(world, 0.62, 0.34, ash);
		float far = is_plain ? 0.0 : flakes(world + 31.0, 0.41, 0.21, ash * 0.8) * 0.6;
		air = over(air, vec3(0.66, 0.64, 0.61), max(near, far) * 0.8 * outside);
	}
	if (rain > 0.0) {
		vec2 wind = normalize(vec2(-0.42 - 0.3 * storm, 1.0));
		float amount = 0.15 + 0.7 * rain;
		float falling = streaks(world, wind, 0.26, 3.4, amount * 0.55);
		float landing = splashes(world, 0.55, amount);
		if (!is_plain) {
			falling = max(falling, 0.7 * streaks(world + 13.0, wind, 0.17, 2.6, amount * 0.5));
			landing += 0.8 * splashes(world + 0.27, 0.37, amount * 0.7);
		}
		// Sheets of heavy rain blow across.
		float sheet = texture(noise, (world - wind * seconds * 5.0) / 37.0).r;
		air = over(air, vec3(0.50, 0.56, 0.60), smoothstep(0.45, 0.85, sheet) * storm * 0.16 * outside);
		air = over(air, vec3(0.70, 0.78, 0.84), falling * (0.24 + 0.16 * rain) * outside);
		air = over(air, vec3(0.72, 0.79, 0.84), min(landing, 1.0) * 0.42 * outside);
	}
	COLOR = air;
}

void light() {
	float share = LIGHT_IS_DIRECTIONAL ? 1.0 : glow;
	LIGHT = vec4(COLOR.rgb * LIGHT_COLOR.rgb * LIGHT_ENERGY * share, LIGHT_COLOR.a * COLOR.a);
}
