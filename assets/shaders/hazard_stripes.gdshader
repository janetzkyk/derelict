shader_type spatial;
// Gelb-Schwarz-Streifen (Art Direction 3.2, Rang 4): physische Gefahr und Kanten. Immer als
// Streifenmuster, nie als Fläche. Farben kommen aus der Palette (globale Uniforms).

global uniform vec4 signal_hazard_yellow;
global uniform vec4 signal_hazard_black;

uniform float stripe_width = 0.12;
uniform float roughness = 0.7;
uniform sampler2D grime_texture : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float wear = 0.35;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float s = step(0.5, fract((world_pos.x + world_pos.z + world_pos.y) / (stripe_width * 2.0)));
	vec3 c = mix(signal_hazard_black.rgb, signal_hazard_yellow.rgb, s);
	float g = texture(grime_texture, world_pos.xz * 0.35).r;
	c *= 1.0 - wear * g;
	ALBEDO = c;
	ROUGHNESS = roughness;
}
