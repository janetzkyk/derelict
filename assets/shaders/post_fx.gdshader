shader_type canvas_item;
// Post-Processing nach dem Tonemapping (Art Direction 5.4): chromatische Aberration
// (pulsabhängig, Bildmitte immer scharf, höchstens wenige Pixel am Rand), Vignette und
// animiertes Film-Grain. Jeder Effekt ist über die Einstellungen bis 0 regelbar.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
// Verschiebung von Rot/Blau am Bildrand in Pixeln (0 = aus).
uniform float aberration_px = 0.0;
// Stärke der Randabdunklung (0 = aus) und deren Verlauf.
uniform float vignette = 0.55;
uniform float vignette_inner = 0.3;
uniform float vignette_outer = 1.0;
// P3-07: Schaden als dunkelroter, entsättigter Rand (0 = aus).
uniform float damage = 0.0;
uniform vec3 damage_color : source_color = vec3(0.35, 0.0, 0.0);
// Grain-Intensität (0.07 = 7 %).
uniform float grain = 0.07;
// Grundanteil des Grains, unabhängig von der Helligkeit (sichtbar auch im Dunkeln).
uniform float grain_floor = 0.6;
// Bildwechsel des Grains pro Sekunde.
uniform float grain_fps = 24.0;

float hash13(vec3 p3) {
	p3 = fract(p3 * 0.1031);
	p3 += dot(p3, p3.zyx + 31.32);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 c = uv - 0.5;
	// Randfaktor: 0 in der Mitte, 1 in den Ecken.
	float edge = clamp(length(c) * 1.4142, 0.0, 1.0);
	vec3 col;
	if (aberration_px > 0.001) {
		vec2 dir = c / max(length(c), 0.0001);
		vec2 off = dir * aberration_px * edge * SCREEN_PIXEL_SIZE;
		col.r = textureLod(screen_tex, uv + off, 0.0).r;
		col.g = textureLod(screen_tex, uv, 0.0).g;
		col.b = textureLod(screen_tex, uv - off, 0.0).b;
	} else {
		col = textureLod(screen_tex, uv, 0.0).rgb;
	}
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float r = length(c * vec2(aspect, 1.0)) * 2.0 / max(aspect, 1.0);
	col *= 1.0 - vignette * smoothstep(vignette_inner, vignette_outer, r);
	if (damage > 0.001) {
		float rim = smoothstep(0.15, 1.0, r) * damage;
		float grey = dot(col, vec3(0.299, 0.587, 0.114));
		col = mix(col, vec3(grey), rim);
		col = mix(col, damage_color * (0.4 + grey), rim * 0.8);
	}
	float frame = floor(TIME * grain_fps);
	float n = hash13(vec3(FRAGCOORD.xy, frame)) - 0.5;
	col += n * grain * (grain_floor + col);
	COLOR = vec4(max(col, vec3(0.0)), 1.0);
}
