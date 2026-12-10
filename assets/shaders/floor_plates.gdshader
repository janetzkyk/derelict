shader_type spatial;
// Ruhiger, prozeduraler Bodenbelag: große Metallplatten mit Fugen, leichte Farbabweichung
// je Platte, großflächiger Schmutz und feuchte (glänzende) Stellen für Horror-Stimmung.

uniform vec4 albedo : source_color = vec4(0.2, 0.21, 0.22, 1.0);
// Plattengröße in Metern (x, z).
uniform vec2 plate_size = vec2(2.0, 2.0);
uniform float seam_width = 0.02;
uniform float seam_shade = 0.4;
uniform float plate_variation = 0.1;
uniform float metallic = 0.5;
uniform float roughness = 0.7;
uniform sampler2D grime_texture : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float grime_scale = 0.08;
uniform float grime_strength = 0.35;
// Feuchte Stellen: wo das Rauschen über der Schwelle liegt, wird der Boden glatt und dunkel.
uniform float wet_threshold = 0.74;
uniform float wet_roughness = 0.15;
// Optionale Mittellinie (z. B. Korridor-Markierung); Breite 0 = aus.
uniform vec4 line_color : source_color = vec4(0.35, 0.27, 0.1, 1.0);
uniform float line_width = 0.0;
// 0 = Linie entlang x, 1 = entlang z.
uniform float line_axis = 0.0;
uniform float line_spacing = 3.0;

varying vec3 world_pos;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	vec2 cell = floor(p / plate_size);
	vec2 local = p - cell * plate_size;
	float seam = step(local.x, seam_width) + step(plate_size.x - seam_width, local.x)
		+ step(local.y, seam_width) + step(plate_size.y - seam_width, local.y);
	vec3 c = albedo.rgb * (1.0 + (hash12(cell) - 0.5) * 2.0 * plate_variation);
	c = mix(c, c * seam_shade, clamp(seam, 0.0, 1.0));
	if (line_width > 0.0) {
		float coord = line_axis < 0.5 ? p.y : p.x;
		float d = abs(fract(coord / line_spacing + 0.5) - 0.5) * line_spacing;
		c = mix(c, line_color.rgb, step(d, line_width * 0.5) * line_color.a);
	}
	float grime = texture(grime_texture, p * grime_scale).r;
	c *= 1.0 - grime_strength * grime;
	float wet = smoothstep(wet_threshold, wet_threshold + 0.06, grime);
	ALBEDO = c * (1.0 - wet * 0.15);
	METALLIC = metallic;
	ROUGHNESS = mix(roughness, wet_roughness, wet);
}
