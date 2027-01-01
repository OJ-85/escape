// Work in metres. Blue holds broken, stretched ridges that wrap in both directions.
vec4 current(vec2 at, vec2 downstream, float bank, float speed) {
	vec2 across = vec2(downstream.y,-downstream.x);
	vec2 water = vec2(dot(at,across),dot(at,downstream) - seconds * speed);
	vec3 eddy = textureLod(noise,water * vec2(0.13,0.07),0.0).rgb;
	vec2 slips = water + vec2(eddy.g, eddy.r) * 0.24;
	float foam = textureLod(noise,slips * vec2(0.28,0.18) - vec2(0.0,seconds*0.04),0.0).b;
	float crest = smoothstep(0.32,0.8,foam) * smoothstep(0.36,0.8,eddy.r);
	float streak = textureLod(noise,slips*vec2(0.53,0.092),0.0).g;
	float lace = smoothstep(0.12,0.64,foam + 0.3*eddy.b);
	float broken = smoothstep(0.44,0.85,streak);
	float light = crest * broken * 0.18 + streak*0.15 + bank * (0.06 + lace*0.48)*smoothstep(0.17,0.68,streak);
	vec4 result = vec4(mix(vec3(0.07,0.17,0.17),vec3(0.77,0.84,0.76),light),0.19 + light*0.69);

	// Leaves rotate and bob at different phases. A short wake trails upstream.
	vec2 cell = floor(water / 2.8);
	float key = hash(cell);
	vec2 p = water - (cell + 0.21 + hash2(cell)*0.58) * 2.8;
	p.x -= (eddy.g - 0.5)*0.27;
	float angle = 6.28*key + 0.65*sin(seconds*1.25 + key*45.0);
	vec2 leaf = mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle))) * p;
	float seed = step(0.62,key);
	float wake = (1.0-smoothstep(0.0,0.036,abs(abs(p.x) + 0.29*p.y - 0.056))) *
		smoothstep(-0.49,-0.09,p.y)*(1.0-smoothstep(-0.09,0.0,p.y));
	float hull = abs(leaf.x)*0.45 + abs(leaf.y);
	float blade = 1.0-smoothstep(0.048,0.082,hull*(0.6+key*0.64));
	result = over(result,vec3(0.77,0.84,0.78),seed*wake*0.24*step(0.01,speed));
	return over(result,mix(vec3(0.27,0.18,0.095),vec3(0.70,0.47,0.18),
		smoothstep(-0.04,0.02,leaf.y)),blade*seed*0.83);
}
