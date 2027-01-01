shader_type canvas_item;
// The open ground of a region. See RegionGroundLook.

const float CELL = 32.0;
const float PERIOD = 4.0;
const float FAR = 4.0;
const float BUILT = 32.0;

// Without a graphics card, and in many browsers, every branch is paid for whether it is taken or
// not. So what counts here is how many textures are named, not how many are needed.

// One pixel per cell: red is the number of the ground plus one, and BUILT more for what was
// built. Green is 1 where a cell and the next ones to the right and below are all built. Blue is
// how far the edge of a road is, and alpha the number of that kind of road plus one.
uniform sampler2D cells : filter_nearest, repeat_disable;
// The same picture. Between the middles of cells the distances are straight lines.
uniform sampler2D edges : filter_linear, repeat_disable;
uniform sampler2DArray colours : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2DArray slopes : hint_normal, filter_linear_mipmap, repeat_enable;
// Its ground, the ground of its pavement, how wide that is, and 1 when its edge was built.
uniform vec4 roads[8];
// First layer, number of matching cuts and kind (RegionGroundLook.Surface).
uniform vec3 surfaces[24];
uniform float join_start;
uniform float salt;
const float FLOOR = 64.0;
const float GRASS = 1.0;
const float WATER = 2.0;
const float STREET = 3.0;
const float SLABS = 4.0;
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

float ground_of(ivec2 cell, float own) {
	float found = floor(texelFetch(cells, clamp(cell, ivec2(0), ivec2(size) - 1), 0).r * 255.0 + 0.5);
	// Missing cells and walls blend as the near side. Floors have a separate threshold.
	return found < 0.5 ? own : found;
}

float most(vec4 of) {
	return max(max(of.x, of.y), max(of.z, of.w));
}

float pick(vec4 from, vec4 by, float wanted) {
	return by.x == wanted ? from.x : by.y == wanted ? from.y : by.z == wanted ? from.z : from.w;
}

// The two grounds with the most say in a spot, and how much the second one has. Every cell
// counts by its distance, which cuts the corners of stairs.
void strongest(vec2 p, float own, out float first, out float second, out float share) {
	vec2 base = floor(p - 0.5);
	vec2 f = p - 0.5 - base;
	ivec2 cell = ivec2(base);
	vec4 found = vec4(
		ground_of(cell, own),
		ground_of(cell + ivec2(1, 0), own),
		ground_of(cell + ivec2(0, 1), own),
		ground_of(cell + ivec2(1, 1), own)
	);
	vec4 weight = vec4(1.0 - f.x, f.x, 1.0 - f.x, f.x) * vec4(1.0 - f.y, 1.0 - f.y, f.y, f.y);
	vec4 sums = vec4(
		dot(vec4(equal(found, found.xxxx)), weight),
		dot(vec4(equal(found, found.yyyy)), weight),
		dot(vec4(equal(found, found.zzzz)), weight),
		dot(vec4(equal(found, found.wwww)), weight)
	);
	float best = most(sums);
	first = pick(found, sums, best);
	vec4 others = sums * vec4(notEqual(found, vec4(first)));
	float next = most(others);
	second = next > 0.0 ? pick(found, others, next) : first;
	share = next / (best + next);
}

vec3 surface(float ground) {
	return surfaces[clamp(int(mod(ground, BUILT)) - 1, 0, 23)];
}

// One patch of a ground. Slabs only move by whole metres, but what grew is also turned.
void sample_ground(
	vec2 p, float lod, float ground, float number, out vec3 colour, out vec3 slope
) {
	float is_built = step(BUILT, ground);
	vec2 shift = floor(vec2(hash(vec2(number, 3.0)), hash(vec2(number, 8.0))) * PERIOD);
	float angle = (1.0 - is_built) * hash(vec2(number, 21.0)) * 6.283;
	vec2 way = vec2(cos(angle), sin(angle));
	mat2 turn = mat2(way, vec2(-way.y, way.x));
	vec2 tile = (turn * p + shift) / PERIOD;
	vec3 info = surface(ground);
	float cut = floor(hash(floor(tile) + salt) * info.y);
	vec3 uv = vec3(tile, info.x + cut);
	colour = textureLod(colours, uv, lod).rgb;
	slope = textureLod(slopes, uv, lod).rgb;
	slope.xy = (slope.xy - 0.5) * turn + 0.5;
}

// The four join paintings use a two-metre repeat. The brush marks themselves break
// up the line at the outer edge. Wet grit collects on the street side of a kerb.
void edge_paint(vec2 p, float lod, float a, float b, float share, float stain,
				inout vec3 colour, inout vec3 slope) {
	if (share < 0.001) {
		return;
	}
	bool kerb = a == SLABS || b == SLABS || b == FLOOR;
	bool grass = a == GRASS || b == GRASS;
	bool wet = a == STREET && stain > 0.39;
	float join = (a == WATER || b == WATER) ? 1.0 :
			grass ? 0.0 : wet ? 3.0 : kerb ? 2.0 : 1.0;
	vec3 uv = vec3(p * 0.5 + 0.18 * stain, join_start + join);
	vec3 paint = textureLod(colours, uv, lod + 1.0).rgb;
	vec3 relief = textureLod(slopes, uv, lod + 1.0).rgb;
	float marks = clamp(paint.g * 2.5, 0.0, 1.0);
	float width = (join == 2.0 ? 0.14 : 0.32) * (0.45 + marks + 0.4 * stain);
	float ink = smoothstep(max(0.5 - width, 0.01), 0.5, share);
	float opacity = ink * (0.43 + 0.42 * marks);
	colour = mix(colour, paint, opacity);
	slope = mix(slope, relief, opacity);
}

void fragment() {
	vec4 cell = texelFetch(cells, clamp(ivec2(floor(at)), ivec2(0), ivec2(size) - 1), 0);
	float own = floor(cell.r * 255.0 + 0.5);
	int road = int(cell.a * 255.0 + 0.5) - 1;
	if (own < 0.5 || own == FLOOR) {
		discard;
	}
	float first;
	float second;
	float share;
	vec2 wander = vec2(noise(at * 1.1), noise(at * 1.1 + 57.0)) - 0.5;
	wander += (vec2(noise(at * 4.7 + 11.0), noise(at * 4.7 + 91.0)) - 0.5) * 0.5;
	// Kerbs were laid straight.
	bool is_straight = texelFetch(cells, clamp(ivec2(floor(at - 0.5)), ivec2(0), ivec2(size) - 1), 0).g > 0.5;
	strongest(is_straight ? at : at + wander * 0.9, own, first, second, share);
	// Never draw a walkable surface over a floor or turn a floor into a road.
	bool threshold = first == FLOOR || second == FLOOR;
	if (first == FLOOR) {
		first = own;
		share = 0.5;
	}
	if (threshold) {
		second = first;
	}
	float soft = is_straight ? 0.04 : 0.19;
	float over = smoothstep(0.5 - soft, 0.5, share) * 0.5;
	float neighbour = threshold ? FLOOR : surface(second).z;
	if (road >= 0) {
		vec4 look = roads[road];
		float edge = FAR * 2.0 * (textureLod(edges, at / size, 0.0).b - 0.5);
		// A dirt track wanders, a kerb does not, but the grass creeps over it.
		float outer = edge - look.z + (look.w > 0.5 ? max(wander.x, 0.0) * 0.5 : wander.x * 1.6);
		float inner = look.z > 0.0 ? edge : outer;
		if (inner < 0.0) {
			first = look.x + 1.0 + BUILT;
			neighbour = look.z > 0.0 ? SLABS : neighbour;
			over = 0.0;
			share = look.z > 0.0 ? 0.5 * smoothstep(-0.5, 0.0, inner) : 0.0;
		} else if (outer < 0.0) {
			first = look.y + 1.0 + BUILT;
			neighbour = inner < -outer ? STREET : surface(own).z;
			over = 0.0;
			share = 0.5 * (1.0 - smoothstep(0.0, 0.36, min(inner, -outer)));
		} else {
			float outside = 0.5 * (1.0 - smoothstep(0.0, 0.45, outer));
			if (outside > share) {
				neighbour = look.z > 0.0 ? SLABS : STREET;
				share = outside;
			}
		}
	}

	// Every patch of ground starts at another metre of the texture, and patches melt together.
	float patch_at = noise(at * 0.13 + 7.0) * 9.0;
	float number = floor(patch_at);
	float melt = smoothstep(0.35, 0.65, patch_at - number);
	float near_patch = melt > 0.5 ? number + 1.0 : number;
	// Two patches of ground are enough: the one with the most say, and either the ground it
	// borders on or the patch it melts into.
	bool is_border = over > 0.004;
	float part = is_border ? over : min(melt, 1.0 - melt);
	float lod = log2(max(length(dFdx(at)), length(dFdy(at))) / PERIOD * float(textureSize(colours, 0).x));
	vec3 colour;
	vec3 slope;
	vec3 other_colour;
	vec3 other_slope;
	sample_ground(at, lod, first, near_patch, colour, slope);
	sample_ground(
		at,
		lod,
		is_border ? second : first,
		is_border ? near_patch : 2.0 * number + 1.0 - near_patch,
		other_colour,
		other_slope
	);
	colour = mix(colour, other_colour, part);
	slope = mix(slope, other_slope, part);
	// Wide stains, so that no two streets have the same grey.
	float stain = noise(at * 0.045 + salt) * 0.6 + noise(at * 0.17 + 31.0) * 0.4;
	// A washed patch crosses several four-metre squares without changing at a chunk.
	float wear = smoothstep(0.52, 0.78, stain + 0.10 * wander.y);
	colour *= 0.89 + 0.22 * stain;
	colour = mix(colour, vec3(0.22, 0.18, 0.13), wear * 0.22);
	edge_paint(at, lod, surface(first).z, neighbour, share, stain, colour, slope);
	// Dirt gathers where two grounds meet.
	colour *= 1.0 - 0.22 * smoothstep(0.25, 0.5, share);
	COLOR = vec4(colour, 1.0) * COLOR;
	NORMAL_MAP = slope;
}
