shader_type canvas_item;
// Draws a group of shadows with a soft edge, and leaves out what is under a roof, where the
// sun does not reach anyway.
render_mode unshaded;

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D cover : repeat_disable, filter_nearest;
uniform vec2 cover_corner;
uniform float per_metre = 32.0;
uniform float strength = 0.4;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy / per_metre;
}

void fragment() {
	vec2 metre = vec2(1.0) / vec2(length(dFdx(world)), length(dFdy(world))) * SCREEN_PIXEL_SIZE;
	float shade = 0.0;
	// Each reading lies between pixels and blends four of them, so four readings are enough.
	for (float x = -1.0; x < 2.0; x += 2.0) {
		for (float y = -1.0; y < 2.0; y += 2.0) {
			shade += textureLod(screen, SCREEN_UV + vec2(x, y) * 0.057 * metre, 0.0).a;
		}
	}
	float roof = step(0.5, texture(cover, (world - cover_corner) / vec2(textureSize(cover, 0))).r);
	COLOR = vec4(0.0, 0.0, 0.0, shade / 4.0 * strength * (1.0 - roof));
}
