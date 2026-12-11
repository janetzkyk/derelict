shader_type spatial;
// Labor-Boden eines Forschungsschiffs: helle, saubere Deckplatten mit feinen Fugen und
// Rillenmuster. Nur stellenweise organischer Befall (feucht, dunkel, schwach leuchtende Adern).

uniform vec4 albedo : source_color = vec4(0.36, 0.38, 0.4, 1.0);
uniform vec2 plate_size = vec2(2.0, 2.0);
uniform float seam_width = 0.02;
uniform float seam_shade = 0.45;
uniform float plate_variation = 0.06;
// Rillenmuster der Platten (Anti-Rutsch), Abstand in Metern.
uniform float groove_spacing = 0.12;
uniform float groove_shade = 0.9;
uniform float metallic = 0.55;
uniform float roughness = 0.5;
uniform sampler2D grime_texture : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float grime_scale = 0.09;
uniform float grime_strength = 0.18;
// Befall: Schwelle (höher = weniger Flecken) und Maßstab.
uniform float infest_threshold = 0.7;
uniform float infest_scale = 0.045;
uniform vec4 infest_color : source_color = vec4(0.1, 0.13, 0.1, 1.0);
// Art Direction 3.2: gedämpftes Rot statt Grün/Türkis.
uniform vec4 vein_color : source_color = vec4(0.6, 0.09, 0.05, 1.0);
uniform float vein_energy = 0.4;
uniform float vein_scale = 0.3;
uniform float vein_width = 0.04;
uniform float pulse_speed = 0.8;
uniform float wet_roughness = 0.08;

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
	vec2 edge = min(local, plate_size - local);
	float seam = 1.0 - smoothstep(seam_width * 0.5, seam_width, min(edge.x, edge.y));
	float h = hash12(cell);
	vec3 c = albedo.rgb * (1.0 + (h - 0.5) * 2.0 * plate_variation);
	// Rillen laufen je Platte abwechselnd in x oder z.
	float axis = step(0.5, fract((cell.x + cell.y) * 0.5));
	float g = fract(mix(p.x, p.y, axis) / groove_spacing);
	c *= mix(1.0, groove_shade, step(0.5, g));
	c = mix(c, c * seam_shade, seam);
	float grime = texture(grime_texture, p * grime_scale).r;
	c *= 1.0 - grime_strength * grime;
	// Befall
	float blob = texture(grime_texture, p * infest_scale + 7.3).r;
	float infest = smoothstep(infest_threshold, infest_threshold + 0.1, blob);
	float field = texture(grime_texture, p * vein_scale + blob * 0.3).r;
	float vein = (1.0 - smoothstep(0.0, vein_width, abs(field - 0.5))) * infest;
	float pulse = 0.5 + 0.5 * sin(TIME * pulse_speed + field * 10.0);
	c = mix(c, infest_color.rgb * (0.7 + 0.6 * field), infest * 0.9);
	ALBEDO = c;
	EMISSION = vein_color.rgb * vein * pulse * vein_energy;
	METALLIC = mix(metallic, 0.2, infest);
	ROUGHNESS = mix(roughness, wet_roughness, infest);
}
