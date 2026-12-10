shader_type canvas_item;
// Blick durch die waagerechten Lüftungsschlitze der Spindtür.

uniform float slit_count = 7.0;
uniform float slit_offset = 0.3;
uniform float darkness = 0.97;
uniform vec3 frame_color : source_color = vec3(0.01, 0.01, 0.012);

void fragment() {
	float band = fract(UV.y * slit_count + slit_offset);
	float gap = smoothstep(0.22, 0.28, band) * smoothstep(0.86, 0.80, band);
	float vignette = smoothstep(0.95, 0.35, distance(UV, vec2(0.5)) * 1.2);
	COLOR = vec4(frame_color, 1.0 - gap * vignette * darkness);
}
