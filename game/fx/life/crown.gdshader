shader_type canvas_item;
// The mesh has a low skirt and a high crown. Bend increases with height.
// The trunk of a bare tree stays put while the long bare tips flex.
uniform vec2 bend;
uniform vec2 contact;
uniform float part;
uniform bool bare;

void vertex() {
	vec2 from_centre = UV * 2.0 - 1.0;
	float radius = min(length(from_centre), 1.0);
	float height = sqrt(max(0.0, 1.0 - radius * radius));
	float weight = bare ? radius * radius : 0.18 + 0.82 * height * height;
	VERTEX += bend * weight;
	// Push stems away from the body, even in the middle of a long hedge.
	vec2 away = VERTEX - contact;
	float distance_here = length(away);
	float push = part * (1.0 - smoothstep(0.0, 78.0, distance_here));
	VERTEX += away * (push / max(20.0, distance_here));
}
