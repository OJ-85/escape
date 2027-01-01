shader_type canvas_item;
// The part of weather_ground.gdshader that is left when nothing is wet and no ash lies: broad
// patches of light and dark. Most days are dry, and this costs a third of the whole shader.

#include "res://game/fx/weather/weather_common.gdshaderinc"

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy / per_metre;
}

void fragment() {
	vec4 lies = ground_patches(texture(noise, world / 61.0).r, texture(noise, world.yx / 23.0 + 0.37).r);
	COLOR = stream(vec4(lies.rgb, lies.a * open_sky(world)), world);
}

void light() {
	LIGHT = vec4(COLOR.rgb * LIGHT_COLOR.rgb * LIGHT_ENERGY, LIGHT_COLOR.a);
}
