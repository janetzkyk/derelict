shader_type canvas_item;
// Rötliches Notlicht-Glühen von oben mit leichten Scanlines für das Hauptmenü.

uniform float intensity = 1.0;
uniform vec3 glow_color : source_color = vec3(0.55, 0.04, 0.03);
uniform float max_alpha = 0.35;
uniform float scanline_density = 900.0;
uniform float scanline_strength = 0.06;

void fragment() {
	float d = distance(UV, vec2(0.5, 0.0));
	float scan = 1.0 - scanline_strength + scanline_strength * sin(UV.y * scanline_density);
	COLOR = vec4(glow_color, smoothstep(0.9, 0.0, d) * max_alpha * intensity * scan);
}
