shader_type canvas_item;
// Enge im Spind: dunkler, weicher Rand. Die Lüftungsschlitze sind echte Geometrie in der
// Tür, dieses Overlay verstärkt nur das Gefühl, eingesperrt zu sein.

uniform float inner_radius = 0.32;
uniform float outer_radius = 0.95;
uniform float strength = 0.85;
uniform vec3 tint : source_color = vec3(0.0, 0.0, 0.0);

void fragment() {
	// Seitenverhältnis ausgleichen, damit die Vignette rund bleibt.
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 p = (UV - vec2(0.5)) * vec2(aspect, 1.0);
	float edge = smoothstep(inner_radius, outer_radius, length(p));
	COLOR = vec4(tint, edge * strength);
}
