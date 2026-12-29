shader_type canvas_item;
// The open ground of a region. See RegionGroundLook.

const float CELL = 32.0;
const float PERIOD = 4.0;
const float FAR = 4.0;

// One pixel per cell: red is the number of the ground plus one, green is 1 for what was built,
// blue is how far the edge of a road is, and alpha the number of that kind of road plus one.
uniform sampler2D cells : filter_nearest, repeat_disable;
uniform sampler2DArray colours : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2DArray slopes : hint_normal, filter_linear_mipmap, repeat_enable;
// Its ground, the ground of its pavement, how wide that is, and 1 when its edge was built.
uniform vec4 roads[8];
uniform vec2 size;
uniform vec2 corner;

varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy / CELL - corner;
}

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

vec2 ground_of(vec2 p) {
	vec2 cell = textureLod(cells, (floor(p) + 0.5) / size, 0.0).rg;
	return vec2(floor(cell.r * 255.0 + 0.5), cell.g);
}

// The two grounds with the most say in a spot, and how much the second one has. Every cell
// counts by its distance, which cuts the corners of stairs.
void strongest(vec2 p, vec2 own, out vec2 first, out vec2 second, out float share) {
	vec2 base = floor(p - 0.5);
	vec2 f = p - 0.5 - base;
	vec2 found[4];
	float weight[4];
	for (int i = 0; i < 4; i++) {
		vec2 step_to = vec2(float(i % 2), float(i / 2));
		found[i] = ground_of(base + step_to + 0.5);
		// Floors and walls are not this shader's to draw, so they count as more of the same.
		if (found[i].x < 0.5) {
			found[i] = own;
		}
		weight[i] = mix(1.0 - f.x, f.x, step_to.x) * mix(1.0 - f.y, f.y, step_to.y);
	}
	float best = -1.0;
	float next = 0.0;
	first = own;
	second = own;
	for (int i = 0; i < 4; i++) {
		float sum = 0.0;
		for (int j = 0; j < 4; j++) {
			sum += found[j].x == found[i].x ? weight[j] : 0.0;
		}
		if (sum > best) {
			best = sum;
			first = found[i];
		}
	}
	for (int i = 0; i < 4; i++) {
		if (found[i].x != first.x) {
			float sum = 0.0;
			for (int j = 0; j < 4; j++) {
				sum += found[j].x == found[i].x ? weight[j] : 0.0;
			}
			if (sum > next) {
				next = sum;
				second = found[i];
			}
		}
	}
	share = next / (best + next);
}

// Distances between the middles of cells are straight lines, so they give a smooth edge.
float edge_at(vec2 p) {
	vec2 base = floor(p - 0.5) + 0.5;
	vec2 f = p - base;
	return FAR * 2.0 * (mix(
		mix(textureLod(cells, base / size, 0.0).b, textureLod(cells, (base + vec2(1.0, 0.0)) / size, 0.0).b, f.x),
		mix(textureLod(cells, (base + vec2(0.0, 1.0)) / size, 0.0).b, textureLod(cells, (base + 1.0) / size, 0.0).b, f.x),
		f.y
	) - 0.5);
}

// One patch of a ground. Slabs only move by whole metres, but what grew is also turned.
void sample_ground(
	vec2 p, vec2 dx, vec2 dy, vec2 ground, float number, out vec3 colour, out vec3 slope
) {
	vec2 shift = floor(vec2(hash(vec2(number, 3.0)), hash(vec2(number, 8.0))) * PERIOD);
	float angle = ground.y > 0.5 ? 0.0 : hash(vec2(number, 21.0)) * 6.283;
	mat2 turn = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle)));
	vec3 uv = vec3((turn * p + shift) / PERIOD, ground.x - 1.0);
	colour = textureGrad(colours, uv, turn * dx, turn * dy).rgb;
	slope = textureGrad(slopes, uv, turn * dx, turn * dy).rgb;
	slope.xy = (slope.xy - 0.5) * turn + 0.5;
}

void fragment() {
	vec4 cell = textureLod(cells, (floor(at) + 0.5) / size, 0.0);
	vec2 own = vec2(floor(cell.r * 255.0 + 0.5), cell.g);
	int road = int(cell.a * 255.0 + 0.5) - 1;
	if (own.x < 0.5) {
		discard;
	}
	vec2 first;
	vec2 second;
	float share;
	vec2 wander = vec2(noise(at * 1.1), noise(at * 1.1 + 57.0)) - 0.5;
	wander += (vec2(noise(at * 4.7 + 11.0), noise(at * 4.7 + 91.0)) - 0.5) * 0.5;
	strongest(at + wander * 0.9, own, first, second, share);
	float soft = 0.16;
	if (first.y + second.y > 1.5) {
		// Kerbs were laid straight.
		strongest(at, own, first, second, share);
		soft = 0.03;
	}
	float over = smoothstep(0.5 - soft, 0.5, share) * 0.5;
	if (road >= 0) {
		vec4 look = roads[road];
		float edge = edge_at(at);
		// A dirt track wanders, a kerb does not, but the grass creeps over it.
		float outer = edge - look.z + (look.w > 0.5 ? max(wander.x, 0.0) * 0.5 : wander.x * 1.6);
		float inner = look.z > 0.0 ? edge : outer;
		if (inner < 0.0) {
			first = vec2(look.x + 1.0, 1.0);
			over = 0.0;
			share = look.z > 0.0 ? 0.5 * smoothstep(-0.5, 0.0, inner) : 0.0;
		} else if (outer < 0.0) {
			first = vec2(look.y + 1.0, 1.0);
			over = 0.0;
			share = 0.5 * (1.0 - smoothstep(0.0, 0.12, inner));
		} else {
			share = max(share, 0.5 * (1.0 - smoothstep(0.0, 0.35, outer)));
		}
	}

	// Every patch of ground starts at another metre of the texture, and patches melt together.
	float patch_at = noise(at * 0.13 + 7.0) * 9.0;
	float number = floor(patch_at);
	float melt = smoothstep(0.35, 0.65, patch_at - number);
	vec3 colour = vec3(0.0);
	vec3 slope = vec3(0.0);
	vec2 dx = dFdx(at) / PERIOD;
	vec2 dy = dFdy(at) / PERIOD;
	for (int i = 0; i < 2; i++) {
		vec2 ground = i == 0 ? first : second;
		float part = i == 0 ? 1.0 - over : over;
		if (part > 0.0) {
			for (int j = 0; j < 2; j++) {
				float weight = part * (j == 0 ? 1.0 - melt : melt);
				if (weight > 0.004) {
					vec3 one_colour;
					vec3 one_slope;
					sample_ground(at, dx, dy, ground, number + float(j), one_colour, one_slope);
					colour += weight * one_colour;
					slope += weight * one_slope;
				}
			}
		}
	}
	// Wide stains, so that no two streets have the same grey.
	float stain = noise(at * 0.045) * 0.6 + noise(at * 0.17 + 31.0) * 0.4;
	colour *= 0.88 + 0.24 * stain;
	// Dirt gathers where two grounds meet.
	colour *= 1.0 - 0.22 * smoothstep(0.25, 0.5, share);
	COLOR = vec4(colour, 1.0) * COLOR;
	NORMAL_MAP = slope;
}
