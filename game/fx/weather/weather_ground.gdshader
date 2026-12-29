shader_type canvas_item;
// Lies between the ground and everything on it. Broad patches of light and dark hide that the
// ground textures repeat every few metres. Rain leaves puddles, and ash leaves drifts.

#include "res://game/fx/weather/weather_common.gdshaderinc"

varying vec2 world;
varying float water;
varying vec2 ripple;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy / per_metre;
}

void fragment() {
	// Two sizes that share no multiple, so the patches themselves do not seem to repeat.
	float broad = texture(noise, world / 61.0).r;
	float middle = texture(noise, world.yx / 23.0 + 0.37).r;
	float patches = (broad + middle - 1.0) * 1.7;
	vec4 lies = vec4(0.05, 0.045, 0.035, clamp(-patches, 0.0, 1.0) * 0.32);
	lies = over(lies, vec3(0.60, 0.56, 0.47), clamp(patches, 0.0, 1.0) * 0.15);

	float fine = texture(noise, world / 9.0 + 0.11).g;
	float drift = smoothstep(0.42, 0.78, middle * 0.55 + fine * 0.6 + ash_cover * 0.35);
	lies = over(lies, vec3(0.47, 0.46, 0.45) * (0.85 + 0.3 * fine), drift * ash_cover * 0.75);

	lies = over(lies, vec3(0.02, 0.025, 0.03), wetness * 0.30);
	float hollow = texture(noise, world / 11.0 + 0.63).r * 0.86 + fine * 0.14;
	hollow -= 0.5 * drained(world + (vec2(fine, middle) - 0.5) * 1.6);
	float edge = 0.79 - 0.08 * wetness;
	// Shallow at the bank, so that the ground shows through and there is no hard edge.
	water = smoothstep(edge - 0.01, edge + 0.06, hollow) * smoothstep(0.15, 0.6, wetness) * open_sky(world);
	float bank = smoothstep(edge - 0.05, edge, hollow) * wetness;
	lies = over(lies, vec3(0.015, 0.018, 0.022), bank * 0.22 + water * 0.22);
	// A little of the sky, in long low waves that the rain keeps moving.
	vec2 drift_by = vec2(seconds * 0.05, -seconds * 0.07);
	float wave = texture(noise, world * vec2(0.28, 0.95) + drift_by).r;
	float chop = texture(noise, world * vec2(0.55, 1.45) - drift_by * 1.3).r;
	ripple = vec2(chop, wave) - 0.5;
	float sheen = smoothstep(0.25, 0.8, wave * 0.6 + chop * 0.4);
	lies = over(lies, vec3(0.40, 0.47, 0.53), water * (0.08 + 0.20 * sheen));

	COLOR = vec4(lies.rgb, lies.a * open_sky(world));
}

void light() {
	// Water throws a lamp back in pieces, most of all right below it.
	vec3 slope = normalize(vec3(ripple * vec2(0.6, 1.5), 1.0));
	vec3 half_way = normalize(LIGHT_DIRECTION + vec3(0.0, 0.0, 1.0));
	float glint = pow(max(dot(slope, half_way), 0.0), 18.0) * water * (LIGHT_IS_DIRECTIONAL ? 0.08 : 0.62);
	LIGHT = vec4((COLOR.rgb + glint / max(COLOR.a, 0.05)) * LIGHT_COLOR.rgb * LIGHT_ENERGY, LIGHT_COLOR.a);
}
