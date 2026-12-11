shader_type spatial;
// Sichtbarer Taschenlampen-Strahl für Stufe „Niedrig" (Art Direction 5.2): additiver
// Kegel mit weichem Rand statt volumetrischem Nebel. Farbe aus der Palette (global).

render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

global uniform vec4 signal_flashlight;

// Helligkeit des Kegels (additiv, klein halten).
uniform float intensity = 0.05;
// Weicher Rand: Exponent auf den Blickwinkel zur Fläche.
uniform float edge_softness = 2.0;
// Abfall entlang des Strahls (0 = Lampe, 1 = Ende).
uniform float length_falloff = 1.6;
// Kurzes Einblenden direkt an der Lampe.
uniform float start_fade = 0.06;

void fragment() {
	float along = clamp(UV.y, 0.0, 1.0);
	float fade = pow(1.0 - along, length_falloff) * smoothstep(0.0, start_fade, along);
	float facing = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), edge_softness);
	ALBEDO = signal_flashlight.rgb * intensity;
	ALPHA = fade * facing;
}
