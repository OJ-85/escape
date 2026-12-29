// What the two weather layers share. Everything is measured in metres of the world, so that
// rain and puddles stay where they are when the camera moves.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D cover : repeat_disable, filter_nearest;
uniform vec2 cover_corner = vec2(0.0);
uniform float per_metre = 32.0;
uniform float seconds = 0.0;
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

// Lays a colour with a coverage over what is already there.
vec4 over(vec4 below, vec3 colour, float share) {
	float total = share + below.a * (1.0 - share);
	vec3 mixed = mix(below.rgb * below.a, colour, share);
	return vec4(mixed / max(total, 0.0001), total);
}
