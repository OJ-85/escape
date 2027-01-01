// What the two weather layers share. Everything is measured in metres of the world, so that
// rain and puddles stay where they are when the camera moves.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D cover : repeat_disable, filter_nearest;
uniform vec2 cover_corner = vec2(0.0);
uniform float per_metre = 32.0;
uniform float seconds = 0.0;
uniform vec2 river_shift = vec2(0.0);
uniform float fog = 0.0;
uniform float rain = 0.0;
uniform float ash = 0.0;
uniform float wetness = 0.0;
uniform float storm = 0.0;
uniform float ash_cover = 0.0;

float hash(vec2 at) {
	vec3 p = fract(vec3(at.xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

vec2 hash2(vec2 at) {
	return vec2(hash(at), hash(at + 71.7));
}

// 1 under the open sky, 0 under a roof.
float open_sky(vec2 at) {
	return 1.0 - step(0.5, texture(cover, (at - cover_corner) / vec2(textureSize(cover, 0))).r);
}

// 1 where the ground swallows water, such as gravel, with soft borders.
float drained(vec2 at) {
	vec2 size = vec2(textureSize(cover, 0));
	vec2 spot = at - cover_corner - 0.5;
	vec2 base = floor(spot) + 0.5;
	vec2 f = spot - floor(spot);
	return mix(
		mix(textureLod(cover, base / size, 0.0).g, textureLod(cover, (base + vec2(1.0, 0.0)) / size, 0.0).g, f.x),
		mix(textureLod(cover, (base + vec2(0.0, 1.0)) / size, 0.0).g, textureLod(cover, (base + 1.0) / size, 0.0).g, f.x),
		f.y
	);
}

// Lays a colour with a coverage over what is already there.
vec4 over(vec4 below, vec3 colour, float share) {
	float total = share + below.a * (1.0 - share);
	vec3 mixed = mix(below.rgb * below.a, colour, share);
	return vec4(mixed / max(total, 0.0001), total);
}

// Broad patches of light and dark on dry ground, from two readings of the noise.
vec4 ground_patches(float broad, float middle) {
	float patches = (broad + middle - 1.0) * 1.7;
	vec4 lies = vec4(0.05, 0.045, 0.035, clamp(-patches, 0.0, 1.0) * 0.32);
	return over(lies, vec3(0.60, 0.56, 0.47), clamp(patches, 0.0, 1.0) * 0.15);
}

#include "res://game/fx/weather/current.gdshaderinc"

float channel(vec2 at) {
	return textureLod(cover,(at-cover_corner)/vec2(textureSize(cover,0)),0.0).b;
}

vec4 stream(vec4 ground, vec2 at) {
	float course = channel(at);
	if (course < 0.1) {
		return ground;
	}
	vec2 along = course < 0.6 ? vec2(0.0,course < 0.4 ? 1.0 : -1.0)
	                          : vec2(course < 0.9 ? 1.0 : -1.0,0.0);
	// The border can cross a chunk. Test the cells in the shared cover image.
	vec2 f = fract(at);
	vec2 side = step(vec2(0.5),f)*2.0-1.0;
	vec2 weight = abs(f-0.5);
	float beside = step(0.1,channel(at + vec2(side.x,0.0)));
	float across = step(0.1,channel(at + vec2(0.0,side.y)));
	float corner = step(0.1,channel(at + side));
	float share = mix(mix(1.0,beside,weight.x),mix(across,corner,weight.x),weight.y);
	float tide = textureLod(noise,at*0.19 + seconds*0.012,0.0).g;
	float bank = 1.0-smoothstep(0.05,0.35,abs(share-0.59 + (tide-0.5)*0.45));
	bool route = course < 0.2;
	vec4 flow = current(route ? at-river_shift : at,route ? vec2(1.0,0.0) : along,bank,route ? 0.0 : 0.61);
	return over(ground,flow.rgb,flow.a);
}
