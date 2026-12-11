shader_type spatial;
// Böden der Art Direction (Abschnitt 2.2, 3.1): der Boden ist die wichtigste Fläche aus
// der Schrägsicht. Muster: 0 = Bodenplatte, 1 = Fliesen (Medbay), 2 = Riffelblech
// (Engineering), 3 = Gitterrost (Schacht, Kabelschächte). Variation über Rauheit (Öl, Wasser).

uniform int pattern = 0;
uniform vec4 albedo : source_color = vec4(0.369, 0.384, 0.4, 1.0);
uniform vec4 seam_color : source_color = vec4(0.118, 0.122, 0.129, 1.0);
uniform vec2 plate_size = vec2(2.0, 2.0);
uniform float seam_width = 0.025;
uniform float plate_variation = 0.05;
uniform float roughness = 0.55;
uniform float metallic = 0.0;
// Riffelblech: Abstand und Größe der Rauten.
uniform float tread_spacing = 0.09;
uniform float tread_size = 0.022;
// Gitterrost: Stababstand und -breite; die Lücken sind fast schwarz.
uniform float grate_spacing = 0.06;
uniform float grate_bar = 0.018;
uniform sampler2D grime_texture : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float grime_scale = 0.09;
uniform float grime_strength = 0.25;
uniform float oil_scale = 0.05;
uniform float oil_strength = 0.35;
// CC0-Materialien (ambientCG, 2026-12-11): ersetzen das prozedurale Muster, wenn use_maps an ist.
// Albedo ist schon entsättigt und auf den Palettenton gezogen (tools/cc0_prepare.gd);
// Alpha = Deckkraft (Gitterrost: Lücken werden fast schwarz). Fugen/Schmutz/Öl bleiben.
// Grafikstufe: Normal-Maps aus auf Niedrig (QualityPreset.surface_normal_maps).
global uniform float surface_normal_maps;
uniform bool use_maps = false;
uniform sampler2D map_albedo : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D map_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D map_roughness : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D map_metallic : hint_default_white, filter_linear_mipmap, repeat_enable;
// Meter pro Texturkachel.
uniform float map_tile = 2.0;
uniform float map_normal_strength = 0.8;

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
	vec3 c = albedo.rgb * (1.0 + (hash12(cell) - 0.5) * 2.0 * plate_variation);
	float rough = roughness;
	float metal = metallic;
	if (use_maps) {
		vec2 uv = p / map_tile;
		vec4 t = texture(map_albedo, uv);
		c = mix(seam_color.rgb * 0.4, t.rgb * (1.0 + (hash12(cell) - 0.5) * 2.0 * plate_variation), t.a);
		rough = texture(map_roughness, uv).r;
		metal = metallic * texture(map_metallic, uv).r;
		if (surface_normal_maps > 0.5) {
			NORMAL_MAP = texture(map_normal, uv).rgb;
		}
		NORMAL_MAP_DEPTH = map_normal_strength;
	} else if (pattern == 2) {
		// Diagonale Rauten des Riffelblechs: glänzende Erhebungen.
		vec2 q = vec2(p.x + p.y, p.x - p.y) * 0.7071 / tread_spacing;
		vec2 f = abs(fract(q) - 0.5) * tread_spacing;
		float tread = 1.0 - smoothstep(tread_size * 0.6, tread_size, max(f.x * 0.45, f.y));
		c *= 1.0 + tread * 0.25;
		rough -= tread * 0.15;
	} else if (pattern == 3) {
		vec2 g = abs(fract(p / grate_spacing) - 0.5) * grate_spacing;
		float bar = max(1.0 - smoothstep(grate_bar * 0.5, grate_bar * 0.7, g.x),
			1.0 - smoothstep(grate_bar * 0.5, grate_bar * 0.7, g.y));
		c = mix(seam_color.rgb * 0.4, c, bar);
	}
	c = mix(c, seam_color.rgb, seam);
	float grime = texture(grime_texture, p * grime_scale).r;
	c *= 1.0 - grime_strength * grime;
	float oil = smoothstep(0.6, 0.78, texture(grime_texture, p * oil_scale + 5.3).r);
	c *= 1.0 - oil * 0.25;
	rough = clamp(mix(rough, 0.12, oil * oil_strength * 2.0), 0.05, 1.0);
	ALBEDO = c;
	ROUGHNESS = rough;
	METALLIC = metal;
}
