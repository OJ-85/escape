shader_type canvas_item;
render_mode unshaded;

// The parent controls damage and lifetime. The age comes from physics so pause freezes it.
uniform float seconds;
uniform float seed_offset;
uniform float radius = 32.0;
uniform float flashes = 1.0;
uniform int kind;
uniform sampler2D puff : filter_linear, repeat_enable;
varying vec2 point;

void vertex() {
	point = VERTEX;
}

float hash(vec2 p) {
	vec3 v = fract(p.xyx * vec3(0.113, 0.174, 0.139));
	v += dot(v, v.yxz + 31.7);
	return fract((v.x + v.y) * v.z);
}

// Separate cells move in different directions. Their edges break up against the wall.
float swirl(vec2 p) {
	vec2 cell = floor(p);
	vec2 d = fract(p);
	d = d * d * (3.0 - 2.0 * d);
	return mix(mix(hash(cell),hash(cell+vec2(1,0)),d.x),
		mix(hash(cell+vec2(0,1)),hash(cell+vec2(1,1)),d.x),d.y);
}

float smoke(vec2 p, float t) {
	vec2 drift = vec2(0.055, 0.091) * t;
	vec2 eddy = vec2(swirl(p*0.036+drift),swirl(p*0.024-drift.yx));
	vec2 q = p + (eddy - 0.5) * 29.0;
	float low = texture(puff,q*0.011 + drift).a;
	vec2 spin = mat2(vec2(0.73,0.68),vec2(-0.68,0.73))*q;
	float high = texture(puff,spin*0.018 - drift.yx + vec2(0.42,0.3)).a;
	return low*0.27 + high*0.24 + eddy.y*0.49;
}

vec4 vapour(vec2 p, float t, float edge, float rim) {
	float roll = swirl(p * 0.027 + t * 0.24);
	vec2 turn = vec2(p.y,-p.x) * (0.13 * sin(t*1.6+roll*4.0));
	float cloud = smoke(p + turn + 20.0 * roll,t);
	float bank = smoothstep(0.66,1.0,edge);
	float lace = swirl(p*0.095 + 3.0*cloud + turn*0.05 + vec2(t*0.41,0));
	cloud += (lace-0.5)*0.36;
	vec3 dye = mix(vec3(0.22,0.24,0.12),vec3(0.78,0.76,0.36),smoothstep(0.13,0.80,cloud));
	dye += vec3(0.14,0.15,0.06)*rim;
	return vec4(dye,0.19+0.45*cloud+0.08*bank+0.15*rim);
}

vec4 acid(vec2 p, float t, float rim) {
	vec2 pos = p * 0.083;
	vec2 cell = floor(pos);
	float age = fract(t*0.94 + hash(cell)*7.0);
	float size = age*(0.1+0.19*hash(cell+5.0));
	float d = length(fract(pos)-0.31-vec2(hash(cell+7.0),hash(cell+2.0))*0.38);
	float bubble = (1.0-smoothstep(0.01,0.10,abs(size-d)))*(1.0-smoothstep(0.76,1.0,age));
	float scum = swirl(p*0.054 + 0.17*t);
	float steam = smoke(p*1.6,t*1.8);
	vec3 dye = mix(vec3(0.27,0.31,0.08),vec3(0.73,0.82,0.22),scum);
	dye += vec3(0.34,0.35,0.18)*(bubble+rim);
	return vec4(mix(dye,vec3(0.83,0.86,0.62),0.57*steam),0.68+0.19*rim);
}

vec4 burn(vec2 p, float t, float edge, float rim) {
	vec2 q = p * vec2(0.051,0.034);
	float fuel = swirl(q*0.76 + vec2(0.0,t*0.74));
	float curl = swirl(q*2.7 + vec2(t*0.8,t*1.42));
	float tongue = swirl(q*1.62 + vec2(fuel+curl*0.92,t*1.88));
	float embers = swirl(q*5.7 + vec2(tongue*2.5,t*4.2));
	float flicker = mix(0.25,0.54,flashes);
	float heat = fuel*0.3 + tongue*0.39 + embers*0.18 + curl*0.13;
	heat = mix(heat, fuel, 0.54-flicker);
	float front = smoothstep(edge-0.18,edge+0.04,seconds*1.86);
	float flame = smoothstep(0.32,0.73,heat+0.12-0.16*edge)*front;
	float ash = smoke(p+10.0*fuel,t*1.22);
	float centre = 1.0-smoothstep(0.0,0.48,edge);
	float hot = smoothstep(0.47,1.0,flame)*embers*1.35;
	vec3 dye = mix(vec3(0.26,0.075,0.03),vec3(1.0,0.33,0.035),flame);
	dye += vec3(0.24,0.62,0.34)*hot;
	if (kind==1) {
		dye = mix(vec3(0.77,0.12,0.04),vec3(1.0,0.77,0.53),flame);
	} else if (kind==2) {
		dye = mix(vec3(0.34,0.13,0.58),vec3(0.66,0.46,0.96),ash);
		flame = 0.01 + 0.10*heat;
	}
	dye = mix(dye,vec3(0.25,0.22,0.21),0.52*ash*(1.0-flame));
	float opacity = 0.16 + flame*0.8 + ash*0.18;
	if (kind>0) {
		float pin = 1.0-smoothstep(1.5,6.0,length(point));
		float spray = smoothstep(0.70,0.87,embers)*smoothstep(0.12,0.73,centre+0.2);
		dye += centre*vec3(0.51,0.52,0.51) + (pin+spray)*vec3(0.58,0.72,0.73);
		opacity += centre+spray;
	}
	return vec4(dye+rim*0.23,clamp(opacity+rim*0.4,0.0,1.0));
}

vec4 blast(vec2 p, float t, float edge, float rim) {
	float moving = min(1.0,seconds*5.2);
	float wave = 1.0-smoothstep(0.0,0.105,abs(edge-moving));
	float light = (1.0-smoothstep(0.0,0.27,seconds))*flashes;
	float plume = smoke(p*(1.45-moving*0.64),t*1.55);
	vec3 smoke_colour = mix(vec3(0.13,0.12,0.12),vec3(0.53,0.49,0.39),plume);
	vec3 dye = mix(smoke_colour,vec3(1.0,0.61,0.19),light);
	dye += wave*vec3(0.49,0.29,0.13);
	float opacity = 0.17+0.42*plume+0.16*light+0.25*(wave+rim);
	return vec4(dye,min(1.0,opacity)*(1.0-smoothstep(0.24,0.78,seconds)));
}

void fragment() {
	float edge = max(UV.x,length(point)/radius);
	float rim = smoothstep(0.93,0.99,edge);
	float time = seconds+seed_offset;
	vec2 p = point + vec2(seed_offset,0.0);
	vec4 ink;
	if (kind==3) {
		ink = vapour(p,time,edge,rim);
	} else if (kind==4) {
		ink = acid(p,time,rim);
	} else if (kind==5) {
		ink = blast(p,time,edge,rim);
	} else {
		ink = burn(p,time,edge,rim);
	}
	// A dangerous patch still has an edge while its parent fades out.
	ink.a *= max(COLOR.a,0.55*rim)*(1.0-step(1.0,edge));
	COLOR = ink;
}
