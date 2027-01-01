shader_type canvas_item;

#include "res://game/fx/weather/weather_common.gdshaderinc"

varying vec2 world;
uniform vec2 foot;
uniform float age = 1.0;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,0.0,1.0)).xy / per_metre;
}

void fragment() {
	vec4 drift = current(world,vec2(0.0,1.0),0.0,0.12);
	float d = distance(world,foot);
	float wave = (1.0-smoothstep(0.0,0.047,abs(d-age*1.5))) * (1.0-smoothstep(0.12,0.85,age));
	float scum = texture(noise,world*0.14 - seconds*0.06).b;
	vec3 ink = mix(COLOR.rgb,drift.rgb,drift.a);
	ink += vec3(0.48,0.55,0.53) * (wave + scum * COLOR.r);
	COLOR = vec4(ink,COLOR.a);
}
