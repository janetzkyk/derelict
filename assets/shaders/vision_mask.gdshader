shader_type canvas_item;
// Dunkelt alles außerhalb der Sichtfläche des Spielers ab (die Fläche ist weiß in `mask`).

uniform sampler2D mask : filter_linear, repeat_disable;
uniform float darkness = 0.94;
uniform vec2 texel = vec2(0.002, 0.003);

void fragment() {
	float m = 0.0;
	for (int x = -2; x <= 2; x++) {
		for (int y = -2; y <= 2; y++) {
			m += texture(mask, UV + vec2(float(x), float(y)) * texel * 1.5).r;
		}
	}
	m /= 25.0;
	COLOR = vec4(0.0, 0.0, 0.0, (1.0 - m) * darkness);
}
