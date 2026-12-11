shader_type spatial;
// CRT-Bildschirm in der Welt (Art Direction 5.4: Scanlines und Wölbung nur auf
// Bildschirmen, nie als Vollbild-Filter). Bernstein-Schrift auf dunklem, gewölbtem Glas.

uniform vec4 screen_color : source_color = vec4(1.0, 0.69, 0.0, 1.0);
uniform float energy = 2.0;
// Scanlines pro Bildschirmhöhe und deren Tiefe.
uniform float scanlines = 90.0;
uniform float scan_depth = 0.35;
// Randabdunklung der gewölbten Röhre.
uniform float curvature_shade = 0.7;
// Langsames Rollen der Zeilen (Zeilen pro Sekunde, kein Flackern).
uniform float roll_speed = 6.0;
// Glas: dunkel und glänzend.
uniform vec4 glass_color : source_color = vec4(0.03, 0.03, 0.03, 1.0);
uniform float glass_roughness = 0.12;

void fragment() {
	vec2 c = UV - 0.5;
	float bulge = 1.0 - curvature_shade * smoothstep(0.25, 0.75, dot(c, c) * 2.0);
	float scan = 1.0 - scan_depth * (0.5 + 0.5 * sin((UV.y * scanlines + TIME * roll_speed) * 6.2832));
	ALBEDO = glass_color.rgb;
	ROUGHNESS = glass_roughness;
	SPECULAR = 0.6;
	EMISSION = screen_color.rgb * energy * scan * bulge;
}
