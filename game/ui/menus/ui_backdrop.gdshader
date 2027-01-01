shader_type canvas_item;
render_mode unshaded;

uniform sampler2D line : source_color, filter_linear_mipmap, repeat_disable;
uniform float seconds = 0.0;
uniform float aspect = 1.7778;
uniform float ui_scale = 1.0;
uniform float grain = 0.008;
uniform float brightness = 1.0;
uniform int act = 1;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Project onto the moving lamp axis. The spill widens with distance.
float search(vec2 p, vec2 lamp, float angle) {
	vec2 d = (p - lamp) * vec2(1.77778, 1.0);
	vec2 axis = vec2(sin(angle), -cos(angle));
	float along = dot(d, axis);
	float across = abs(dot(d, vec2(axis.y, -axis.x)));
	float width = max(.001, .004 + along * .13);
	float halo = .00022 / (.00012 + dot(d, d));
	return halo + (1.0 - smoothstep(.1, 1., across / width))
			* smoothstep(.0, .026, along) * max(.0, 1. - along * 1.35);
}

float rain(vec2 p) {
	vec2 cell = vec2((p.x + .21 * p.y) * 295., (p.y - seconds * .86) * 11.);
	float phase = hash(floor(cell));
	vec2 lane = abs(fract(cell) - vec2(.5));
	return smoothstep(.70, .97, phase) * (1. - smoothstep(.0, .14, lane.x))
			* (1. - smoothstep(.0, .33, lane.y));
}

void fragment() {
	vec2 p = vec2((UV.x - .5) * aspect / 1.77778 + .5, UV.y);
	vec2 cloud = p * vec2(6., 5.) - seconds * vec2(.036, .01);
	float mist = noise(cloud) * .66 + noise(cloud * 3.2) * .34;
	float bank = 1. - smoothstep(.01, .54, abs(p.y - .59));
	vec3 sky = act == 1 ? vec3(.19, .27, .33) :
			(act == 2 ? vec3(.44, .265, .13) : vec3(.34, .41, .40));
	vec3 beam = vec3(.79, .84, .82);
	float shafts = search(p, vec2(.5372, .364), .68 + .58 * sin(seconds * .21));
	shafts += search(p, vec2(.8427, .439), -.68 + .65 * sin(seconds * .16));
	vec3 colour = vec3(.018, .027, .039) + sky * bank * (.40 + mist * .82);
	colour += shafts * beam * (.28 + mist * .54);
	// The separate wire painting occupies the upper left of the sheet.
	// Derivatives must be taken before the branches, even on the last row
	// of a cutout. Only sample the two layers where they can be visible.
	vec2 dx = dFdx(p);
	vec2 dy = dFdy(p);
	if (p.y > .31 && p.y < .8 && (p.y >= .37 || fract(p.x) > .2)) {
		vec4 concrete = textureGrad(line, vec2(fract(p.x), p.y), dx, dy);
		colour = mix(colour, concrete.rgb * .84, concrete.a);
	}
	colour += beam * shafts * .10;
	float low = noise(vec2(p.x * 7. + seconds * .09, p.y * 16.));
	colour += sky * low * (1. - smoothstep(.0, .23, abs(p.y - .715))) * .62;
	colour *= 1. - .94 * smoothstep(.69, .78, p.y);
	vec2 wire = p - vec2(.679, .530);
	float edge = min(min(wire.x, wire.y), min(.13333 - wire.x, .35555 - wire.y));
	if (edge > 0.) {
		vec4 figure = textureGrad(line, wire + vec2(24.) / vec2(7680., 4320.), dx, dy);
		float alpha = figure.a * smoothstep(.0, .004, edge) * (1. - smoothstep(.79, .885, p.y));
		colour = mix(colour, figure.rgb, alpha);
	}
	colour += rain(vec2(p.x * 1.77778, p.y)) * beam * (.05 + mist * .09 + shafts * .1);
	float cover = clamp(ui_scale / aspect * .72 - .4, .0, .25);
	colour *= mix(.13, 1., smoothstep(.16 + cover, .60 + cover, UV.x));
	colour += (hash(floor(FRAGCOORD.xy)) - .5) * grain;
	COLOR = vec4(colour * brightness, 1.);
}
