shader_type canvas_item;

// The folded sheet. Drawn twice: as the paper itself, and as a veil over what is explored.
uniform vec2 cells = vec2(100.0);
uniform vec4 paper : source_color = vec4(0.8, 0.74, 0.6, 1.0);
uniform vec4 stain : source_color = vec4(0.45, 0.33, 0.2, 1.0);
uniform bool is_veil = false;
uniform sampler2D pulp : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D explored : filter_linear, repeat_disable;

const vec2 FOLDS = vec2(4.0, 3.0);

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

float cloud(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.1 + 7.0) * 0.3 + noise(p * 4.3 + 19.0) * 0.15;
}

// Light on one side of a crease and shade on the other.
float crease(float at, float count, float width) {
	float off = (fract(at * count + 0.5) - 0.5) / count * width;
	float is_inside = step(0.5 / count, at) * step(at, 1.0 - 0.5 / count);
	return is_inside * (exp(-pow(off - 0.4, 2.0) * 3.0) - exp(-pow(off + 0.4, 2.0) * 3.0));
}

void fragment() {
	vec2 p = UV * cells;
	vec3 colour = paper.rgb * (0.9 + 0.16 * cloud(p * 0.05));
	colour += 0.035 * (crease(UV.x, FOLDS.x, cells.x) + crease(UV.y, FOLDS.y, cells.y));
	float blot = smoothstep(0.62, 0.8, cloud(p * 0.021 + 3.0));
	vec2 rim = min(UV, 1.0 - UV) * cells;
	float worn = exp(-min(rim.x, rim.y) * 0.22) * (0.5 + cloud(p * 0.2));
	colour = mix(colour, stain.rgb, clamp(blot * 0.16 + worn * 0.55, 0.0, 0.7));
	colour = mix(colour, texture(pulp, UV).rgb, 0.66);
	float alpha = 1.0;
	if (is_veil) {
		float seen = texture(explored, UV).r + (cloud(p * 0.45) - 0.5) * 0.7;
		alpha = 1.0 - smoothstep(0.36, 0.6, seen);
	}
	COLOR = vec4(colour, alpha);
}
