shader_type canvas_item;

void fragment() {
	float distance_from_centre = distance(UV, vec2(0.5));
	COLOR = vec4(vec3(1.0 - smoothstep(0.1, 0.5, distance_from_centre)), 1.0);
}
