shader_type canvas_item;
// Lies between the ground and everything on it. Broad patches of light and dark hide that the
// ground textures repeat every few metres. Rain leaves puddles, and ash leaves drifts.

#include "res://game/fx/weather/weather_common.gdshaderinc"

varying vec2 world;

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
	float hollow = texture(noise, world / 14.0 + 0.63).r * 0.75 + fine * 0.25;
	float edge = 0.80 - 0.10 * wetness;
	float puddle = smoothstep(edge, edge + 0.035, hollow) * smoothstep(0.15, 0.6, wetness);
	// The sky moves in the puddles, because rain keeps shaking them.
	float shake = texture(noise, world / 1.9 + vec2(seconds * 0.05, -seconds * 0.04)).g;
	vec3 mirrored = mix(vec3(0.16, 0.19, 0.22), vec3(0.42, 0.48, 0.53), smoothstep(0.1, 0.95, shake));
	lies = over(lies, mirrored, puddle * 0.55);
	float rim = smoothstep(edge - 0.02, edge, hollow) * (1.0 - smoothstep(edge, edge + 0.02, hollow));
	lies = over(lies, vec3(0.02), rim * wetness * 0.35);

	COLOR = vec4(lies.rgb, lies.a * open_sky(world));
}
