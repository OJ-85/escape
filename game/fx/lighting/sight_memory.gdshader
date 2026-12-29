shader_type canvas_item;
// Draws the world outside the player's sight as dim, grey memory, rooms that were never seen as
// a roof, and fog over all of it.
// The two textures hold how far each ray got, in world units (see sight_field.gd).
render_mode unshaded;

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D cone_rays : repeat_disable, filter_nearest;
uniform sampler2D near_rays : repeat_enable, filter_nearest;
uniform vec2 origin;
uniform float facing;
uniform float half_angle;
uniform float angle_edge;
uniform float sight_range;
uniform float range_edge;
uniform float near_radius;
uniform float near_edge;
uniform float wall_reveal;
uniform float memory_brightness;
uniform float memory_colour;
uniform sampler2D unseen : repeat_disable, filter_linear;
uniform vec2 unseen_corner;
uniform float per_metre = 32.0;
uniform sampler2D roof : source_color, repeat_enable, filter_linear_mipmap;
uniform float roof_metres = 4.0;
uniform vec3 roof_light;
uniform float fog;
uniform vec3 fog_colour;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float reached(float ray, float distance_here) {
	return 1.0 - smoothstep(ray + wall_reveal - 3.0, ray + wall_reveal, distance_here);
}

// Between two rays on the same wall, 1/distance is close to linear, so blend that. Across a
// corner the rays differ a lot: compare with each of them first, so the corner stays sharp.
float reached_between(float a, float b, float share, float distance_here) {
	if (abs(a - b) < 0.2 * min(a, b)) {
		return reached(1.0 / mix(1.0 / a, 1.0 / b, share), distance_here);
	}
	return mix(reached(a, distance_here), reached(b, distance_here), share);
}

float clear_cone(float angle, float distance_here) {
	int count = textureSize(cone_rays, 0).x;
	float at = clamp((angle / half_angle + 1.0) * 0.5, 0.0, 1.0) * float(count - 1);
	int left = int(floor(at));
	int right = min(left + 1, count - 1);
	float a = max(texelFetch(cone_rays, ivec2(left, 0), 0).r, 0.01);
	float b = max(texelFetch(cone_rays, ivec2(right, 0), 0).r, 0.01);
	return reached_between(a, b, fract(at), distance_here);
}

float clear_near(float angle, float distance_here) {
	int count = textureSize(near_rays, 0).x;
	float at = fract(angle / TAU + 1.0) * float(count);
	int left = int(floor(at)) % count;
	int right = (left + 1) % count;
	float a = max(texelFetch(near_rays, ivec2(left, 0), 0).r, 0.01);
	float b = max(texelFetch(near_rays, ivec2(right, 0), 0).r, 0.01);
	return reached_between(a, b, fract(at), distance_here);
}

void fragment() {
	vec2 offset = world - origin;
	float distance_here = length(offset);
	float angle = distance_here > 0.001 ? atan(offset.y, offset.x) : facing;
	float turned = mod(angle - facing + PI, TAU) - PI;

	float cone = 1.0 - smoothstep(half_angle - angle_edge, half_angle, abs(turned));
	cone *= 1.0 - smoothstep(sight_range - range_edge, sight_range, distance_here);
	cone *= clear_cone(turned, distance_here);
	float near = 1.0 - smoothstep(near_radius - near_edge, near_radius, distance_here);
	near *= clear_near(turned, distance_here);
	float seen = max(cone, near);

	vec3 now = texture(screen, SCREEN_UV).rgb;
	float grey = dot(now, vec3(0.299, 0.587, 0.114));
	vec3 memory = mix(vec3(grey), now, memory_colour);

	vec2 metre = world / per_metre;
	float hidden = texture(unseen, (metre - unseen_corner) / vec2(textureSize(unseen, 0))).r;
	vec3 cover = texture(roof, metre / roof_metres).rgb * roof_light;
	// The line is where a room ends, so its walls stay in view.
	memory = mix(memory, cover, smoothstep(0.35, 0.5, hidden)) * memory_brightness;

	// What is out of sight is also behind the fog, wherever it is.
	memory = mix(memory, fog_colour * memory_brightness, fog * 0.92);
	now = mix(now, fog_colour, fog * smoothstep(0.0, sight_range, distance_here));
	COLOR = vec4(mix(memory, now, seen), 1.0);
}
