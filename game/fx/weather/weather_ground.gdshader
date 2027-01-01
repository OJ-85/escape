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

// A trickle at a roof edge, a falling bead, then a short ring beneath it.
float eaves(vec2 at) {
	return step(0.25,textureLod(cover,(at-cover_corner)/vec2(textureSize(cover,0)),0.0).r);
}

float spill(vec2 at) {
	vec2 f = fract(at);
	vec2 side = step(vec2(0.5),f)*2.0-1.0;
	vec2 edge = min(f,1.0-f);
	vec2 gutter = vec2(eaves(at+vec2(side.x,0.0)),eaves(at+vec2(0.0,side.y)));
	if (max(gutter.x,gutter.y) < 0.5) {
		return 0.0;
	}
	bool vertical = gutter.x > 0.5 && (gutter.y < 0.5 || edge.x < edge.y);
	float away = vertical ? edge.x : edge.y;
	float key = hash(floor(at));
	float across = (vertical ? f.y : f.x) - (0.31 + key*0.38);
	float age = fract(seconds*(1.64 + key*0.7) + key*15.0);
	float fall = min(1.0,age*2.7);
	float distance_to_wall = (0.2 + key*0.1)*fall*fall;
	float drip = length(vec2(across,away-distance_to_wall));
	float bead = 1.0-smoothstep(0.01,0.055,drip);
	float hit = max(0.0,age-0.37);
	float ring = (1.0-smoothstep(0.0,0.036,abs(drip-hit*0.3)))*(1.0-age);
	float trickle = (1.0-smoothstep(0.01,0.06,abs(across + sin(away*24.0+key)*0.03))) *
		(1.0-smoothstep(0.0,0.29,away));
	return max(trickle*0.45,max(bead*(1.0-smoothstep(0.35,0.44,age)),ring));
}

void fragment() {
	// Two sizes that share no multiple, so the patches themselves do not seem to repeat.
	float broad = texture(noise, world / 61.0).r;
	float middle = texture(noise, world.yx / 23.0 + 0.37).r;
	vec4 lies = ground_patches(broad, middle);

	float fine = texture(noise, world / 9.0 + 0.11).g;
	float drift = smoothstep(0.42, 0.78, middle * 0.55 + fine * 0.6 + ash_cover * 0.35);
	lies = over(lies, vec3(0.47, 0.46, 0.45) * (0.85 + 0.3 * fine), drift * ash_cover * 0.75);

	if (ash_cover > 0.0) {
		// Once a fleck settles it stays fixed to this grain of the ground.
		vec2 cell = floor(world*6.0);
		float settled = step(hash(cell),ash_cover*0.65);
		vec2 fleck = fract(world*6.0) - 0.24 - hash2(cell)*0.52;
		float size = length(fleck*vec2(0.62,1.2));
		lies = over(lies,vec3(0.71,0.65,0.56),settled*drift*(1.0-smoothstep(0.03,0.21,size))*0.6);
	}
	lies = over(lies, vec3(0.02, 0.025, 0.03), wetness * 0.30);
	// Bend the repeated hollows by the local slope. Use the same world samples
	// at all levels of rain so a pool fills and recedes without moving.
	vec2 basin = world + (vec2(middle, broad) - 0.5) * vec2(4.0, 5.0);
	float hollow = texture(noise, basin / 11.0 + 0.63).r * 0.67 +
		middle * 0.20 + fine * 0.13;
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

	if (rain > 0.0) {
		float run = texture(noise, world*vec2(0.28,0.053) - vec2(0.0,seconds*0.036)).b;
		lies = over(lies, vec3(0.54,0.64,0.69), wetness * bank * smoothstep(0.47,0.91,run)*0.24);
		lies = over(lies, vec3(0.75,0.84,0.89), rain*spill(world)*0.72);
	}
	COLOR = stream(vec4(lies.rgb, lies.a * open_sky(world)), world);
}

void light() {
	// Water throws a lamp back in pieces, most of all right below it.
	vec3 slope = normalize(vec3(ripple * vec2(0.6, 1.5), 1.0));
	vec3 half_way = normalize(LIGHT_DIRECTION + vec3(0.0, 0.0, 1.0));
	float glint = pow(max(dot(slope, half_way), 0.0), 18.0) * water * (LIGHT_IS_DIRECTIONAL ? 0.08 : 0.62);
	if (!LIGHT_IS_DIRECTIONAL) {
		// Broken upright reflection, displaced along the wave. Only actual light reaches it.
		vec2 delta = LIGHT_DIRECTION.xy + ripple*vec2(0.12,0.17);
		delta.y += 0.23;
		float streak = 1.0-smoothstep(0.014,0.16,abs(delta.x));
		glint += water * streak * (1.0-smoothstep(0.04,0.55,abs(delta.y))) *
			(0.49 + ripple.y*0.75);
	}
	LIGHT = vec4((COLOR.rgb + glint / max(COLOR.a, 0.05)) * LIGHT_COLOR.rgb * LIGHT_ENERGY, LIGHT_COLOR.a);
}
