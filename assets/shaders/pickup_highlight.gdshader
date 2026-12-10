shader_type spatial;
// Overlay für aufhebbare Items: pulsierender Randschein (Fresnel) in der Item-Farbe,
// damit interagierbare Objekte sich klar von der Deko abheben.
render_mode blend_add, unshaded, cull_back, depth_draw_never;

uniform vec4 glow_color : source_color = vec4(1.0, 0.8, 0.3, 1.0);
uniform float rim_power = 2.0;
uniform float rim_strength = 2.2;
// Grundschein auf der ganzen Fläche (auch frontal sichtbar).
uniform float base_strength = 0.18;
uniform float pulse_speed = 3.0;
uniform float pulse_min = 0.45;

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	float pulse = mix(pulse_min, 1.0, 0.5 + 0.5 * sin(TIME * pulse_speed));
	ALBEDO = glow_color.rgb * (rim * rim_strength + base_strength) * pulse;
}
