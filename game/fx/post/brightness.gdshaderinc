// The player's brightness setting. It lifts the dark and leaves black and white where they are.

uniform float brightness = 1.0;

vec3 brightened(vec3 colour) {
	return pow(max(colour, 0.0), vec3(1.0 / brightness));
}
