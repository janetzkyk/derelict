shader_type canvas_item;
// Verzerrung beim Jumpscare: Farbversatz (chromatische Aberration) und Wellen.
// strength 0..1 wird per Code gesteuert.

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float aberration = 0.018;
uniform float wobble = 0.012;
uniform float wobble_frequency = 38.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 from_center = uv - vec2(0.5);
	uv += vec2(sin(uv.y * wobble_frequency + TIME * 40.0), cos(uv.x * wobble_frequency * 0.7 + TIME * 33.0)) * wobble * strength;
	vec2 shift = from_center * aberration * strength;
	float r = texture(screen_texture, uv + shift).r;
	float g = texture(screen_texture, uv).g;
	float b = texture(screen_texture, uv - shift).b;
	float vignette = 1.0 - smoothstep(0.35, 0.85, length(from_center)) * 0.6 * strength;
	COLOR = vec4(vec3(r, g, b) * vignette, 1.0);
}
