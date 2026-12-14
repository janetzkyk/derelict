shader_type spatial;
// Wände, Schotten und Spinde im Look der Art Direction (Abschnitt 2, 3, 5.3):
// Paneele in dicken Anthrazit-Rahmen, Gummi-Fußleiste, Oberkante als dunkler Rahmen,
// Variation über Rauheit (Schmutz, Öl). Wand-Cutaway: Wände zwischen Kamera und Spieler
// werden auf `cut_height` abgeschnitten (nicht transparent), die Schnittfläche ist ein
// flacher, dunkler Deckel (cut_cap_color). Der Schnitt folgt `cutaway_origin`, einer
// geglätteten Spielerposition (CameraRig, ca. 0,15 s), damit er nicht flackert.
// Schatten wirft eine ungeschnittene Kopie (ShadowProxy), diese Fläche selbst wirft keinen.

render_mode cull_disabled;

global uniform vec3 cutaway_origin;
// 1 = Cutaway an (Draufsicht), 0 = aus (Ego-Ansicht aus dem Spind).
global uniform float cutaway_strength;
global uniform vec4 cut_cap_color;
global uniform vec4 signal_hazard_yellow;
global uniform vec4 signal_hazard_black;

uniform bool cutaway_enabled = true;
// Schnitthöhe (Art Direction: 1,0-1,2 m) und Oberkante der Wand.
uniform float cut_height = 1.1;
uniform float wall_top = 3.0;
// Röhre um die Linie Kamera -> Spieler, in der geschnitten wird.
uniform float cut_radius = 2.6;
uniform float cut_feather = 0.9;
uniform float target_height = 0.9;
uniform float cut_end = 0.985;
// Alle Wände auf der Kameraseite des Spielers (weiter als `stub_margin` Richtung +Z) sind
// geschnitten; über `stub_ramp` Meter sinkt die Oberkante weich ab.
uniform float stub_margin = 0.7;
uniform float stub_ramp = 0.6;

// 0 = Wand (Paneele), 1 = Schott (Türblatt, lokale Koordinaten), 2 = Spind/Gerät (lackiert).
uniform int style = 0;
uniform vec4 panel_color : source_color = vec4(0.29, 0.333, 0.376, 1.0);
uniform vec4 frame_color : source_color = vec4(0.169, 0.176, 0.188, 1.0);
uniform vec4 base_color : source_color = vec4(0.118, 0.122, 0.129, 1.0);
uniform vec2 panel_size = vec2(2.0, 1.2);
uniform float frame_width = 0.07;
// Fase: heller Streifen an der Rahmenkante, fängt Streiflicht.
uniform float bevel_width = 0.02;
uniform float bevel_shade = 1.45;
uniform float base_height = 0.16;
uniform float top_band = 0.22;
uniform float panel_variation = 0.06;
uniform float panel_roughness = 0.55;
uniform float frame_roughness = 0.62;
uniform float metallic = 0.0;
// Gelb-Schwarz-Streifen am Sockel (Kapseldeck) und an den Kanten der Schotten.
uniform bool hazard_base = false;
uniform float hazard_height = 0.32;
uniform float hazard_stripe = 0.14;
uniform float door_hazard_edge = 0.16;
uniform vec2 door_size = vec2(2.0, 2.5);
uniform sampler2D grime_texture : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float grime_scale = 0.18;
uniform float grime_strength = 0.35;
// Ölige, glattere Stellen (Variation über Rauheit statt Farbe).
uniform float wet_strength = 0.25;

// CC0-Texturen (2026-12-11), je Zone optional: Paneel, Rahmen (Lack), Sockel (Gummi).
// Ohne Textur bleibt alles wie bisher. Die Textur moduliert nur die Helligkeit der Zonenfarbe
// (Verhältnis zum Mittelwert aus der kleinsten Mipmap), dadurch bleibt der Palettenton
// erhalten (entsättigt) und das Ergebnis wird auf ALBEDO_MIN..ALBEDO_MAX begrenzt.
// Rauheit: Abweichung vom Mittelwert der Rauheitstextur. Projektion wie das Paneelraster
// (Wandebene, Krone in XZ), keine Mesh-UVs nötig. Normal-Maps nur, wenn der globale
// Schalter `surface_normal_maps` (Grafikstufe) an ist.
global uniform float surface_normal_maps;
uniform bool use_panel_tex = false;
uniform sampler2D panel_albedo_tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D panel_normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D panel_rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform bool use_frame_tex = false;
uniform sampler2D frame_albedo_tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D frame_normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D frame_rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform bool use_base_tex = false;
uniform sampler2D base_albedo_tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D base_normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D base_rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
// Meter pro Texturkachel: 1K-Textur auf 4 m = 256 px/m (Art Direction 3.3).
uniform float tex_tile = 4.0;
// Stärke der Helligkeits-Modulation und der Normal-Map.
uniform float tex_strength = 1.0;
uniform float tex_normal_strength = 0.7;
const float ALBEDO_MIN = 0.102;
const float ALBEDO_MAX = 0.784;
// Kleinste Mipmap einer 1K-Textur = Mittelwert.
const float MEAN_LOD = 10.0;

varying vec3 world_pos;
varying vec3 world_normal;
varying vec3 local_pos;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float stripes(vec2 p) {
	return step(0.5, fract((p.x + p.y) / (hazard_stripe * 2.0)));
}

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

// Zonenfarbe mit Textur-Helligkeit; Ergebnis bleibt im Palettenton und in den Albedo-Grenzen.
vec3 textured_color(vec3 base, sampler2D tex, vec2 uv) {
	float k = luma(texture(tex, uv).rgb) / max(luma(textureLod(tex, uv, MEAN_LOD).rgb), 0.01);
	return clamp(base * mix(1.0, k, tex_strength), vec3(ALBEDO_MIN), vec3(ALBEDO_MAX));
}

float textured_rough(float base, sampler2D tex, vec2 uv) {
	return clamp(base + (texture(tex, uv).r - textureLod(tex, uv, MEAN_LOD).r), 0.05, 1.0);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	local_pos = VERTEX;
}

void fragment() {
	if (cutaway_enabled && cutaway_strength > 0.5) {
		vec3 o = cutaway_origin;
		float k = smoothstep(stub_margin, stub_margin + stub_ramp, world_pos.z - o.z);
		vec3 cam = CAMERA_POSITION_WORLD;
		vec3 seg = o + vec3(0.0, target_height, 0.0) - cam;
		float t = clamp(dot(world_pos - cam, seg) / max(dot(seg, seg), 0.0001), 0.0, 1.0);
		if (t < cut_end) {
			float d = length(world_pos - (cam + seg * t));
			k = max(k, smoothstep(cut_radius, cut_radius - cut_feather, d));
		}
		// Höhen relativ zum Deck des Spielers (Schiff mit mehreren Decks, P3-02).
		if (world_pos.y - o.y > mix(wall_top + 1.0, cut_height, k)) {
			discard;
		}
	}
	if (!FRONT_FACING) {
		// Schnittdeckel: flach und dunkel, unabhängig vom Licht.
		ALBEDO = vec3(0.0);
		SPECULAR = 0.0;
		ROUGHNESS = 1.0;
		EMISSION = cut_cap_color.rgb;
	} else {
		vec3 n = abs(world_normal);
		vec3 c;
		// Zone für die Texturen: 0 keine (Gefahrenstreifen), 1 Paneel, 2 Rahmen, 3 Sockel.
		int region = 1;
		vec2 panel_offset = vec2(0.0);
		float rough = panel_roughness;
		float along;
		float h;
		float side;
		if (style == 1) {
			along = local_pos.x + door_size.x * 0.5;
			h = local_pos.y + door_size.y * 0.5;
			side = 0.0;
		} else {
			along = n.x > n.z ? world_pos.z : world_pos.x;
			h = world_pos.y;
			side = n.x > n.z ? floor(world_pos.x) : floor(world_pos.z);
		}
		if (n.y > max(n.x, n.z) && style != 1) {
			// Wandkrone: dunkler Rahmen, von oben gut als Kante lesbar.
			c = frame_color.rgb;
			region = 2;
			rough = frame_roughness;
		} else if (style == 2) {
			c = panel_color.rgb;
		} else {
			vec2 size = style == 1 ? vec2(door_size.x, door_size.y) : panel_size;
			vec2 cell = floor(vec2(along / size.x, h / size.y));
			vec2 local = vec2(along, h) - cell * size;
			vec2 edge = min(local, size - local);
			float e = min(edge.x, edge.y);
			float fw = style == 1 ? frame_width * 1.8 : frame_width;
			c = panel_color.rgb * (1.0 + (hash12(cell + side * 17.0) - 0.5) * 2.0 * panel_variation);
			// Jedes Paneel zeigt einen anderen Ausschnitt (Fugen liegen unter dem Rahmen).
			panel_offset = vec2(hash12(cell + 3.7), hash12(cell + 9.1)) * tex_tile;
			if (e < fw) {
				c = frame_color.rgb;
				region = 2;
				rough = frame_roughness;
				if (e > fw - bevel_width) {
					c *= bevel_shade;
				}
			}
			if (style == 0) {
				if (h < base_height) {
					c = base_color.rgb;
					region = 3;
					rough = 0.9;
				} else if (h > wall_top - top_band) {
					c = frame_color.rgb;
					region = 2;
					rough = frame_roughness;
				}
				if (hazard_base && h < hazard_height && h > base_height) {
					c = mix(signal_hazard_black.rgb, signal_hazard_yellow.rgb, stripes(vec2(along, h)));
					region = 0;
				}
			} else {
				// Schott: Gelb-Schwarz an den senkrechten Kanten.
				if (along < door_hazard_edge || along > door_size.x - door_hazard_edge) {
					c = mix(signal_hazard_black.rgb, signal_hazard_yellow.rgb, stripes(vec2(along, h)));
					region = 0;
				}
			}
		}
		// CC0-Texturen je Zone (nur wenn gesetzt; sonst unverändert).
		bool crown = n.y > max(n.x, n.z) && style != 1;
		vec2 t_uv = (crown ? world_pos.xz : vec2(along, h) + (region == 1 ? panel_offset : vec2(0.0))) / tex_tile;
		vec3 n_ts = vec3(0.5, 0.5, 1.0);
		bool has_normal = false;
		bool want_normal = surface_normal_maps > 0.5;
		if (region == 1 && use_panel_tex) {
			c = textured_color(c, panel_albedo_tex, t_uv);
			rough = textured_rough(rough, panel_rough_tex, t_uv);
			if (want_normal) { n_ts = texture(panel_normal_tex, t_uv).rgb; has_normal = true; }
		} else if (region == 2 && use_frame_tex) {
			c = textured_color(c, frame_albedo_tex, t_uv);
			rough = textured_rough(rough, frame_rough_tex, t_uv);
			if (want_normal) { n_ts = texture(frame_normal_tex, t_uv).rgb; has_normal = true; }
		} else if (region == 3 && use_base_tex) {
			c = textured_color(c, base_albedo_tex, t_uv);
			rough = textured_rough(rough, base_rough_tex, t_uv);
			if (want_normal) { n_ts = texture(base_normal_tex, t_uv).rgb; has_normal = true; }
		}
		if (has_normal) {
			// Tangente = Richtung, in der t_uv.x wächst; Bitangente = t_uv.y (keine Mesh-UVs nötig).
			vec3 nw = normalize(world_normal);
			vec3 tan_w;
			vec3 bin_w;
			if (style == 1) {
				tan_w = normalize(MODEL_MATRIX[0].xyz);
				bin_w = normalize(MODEL_MATRIX[1].xyz);
			} else if (crown) {
				tan_w = vec3(1.0, 0.0, 0.0);
				bin_w = vec3(0.0, 0.0, 1.0);
			} else {
				tan_w = n.x > n.z ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
				bin_w = vec3(0.0, 1.0, 0.0);
			}
			vec3 p = n_ts * 2.0 - 1.0;
			// OpenGL-Normal-Map: Grün zeigt im Bild nach oben = Richtung kleinerer t_uv.y.
			p.y = -p.y;
			p.xy *= tex_normal_strength;
			NORMAL = normalize((VIEW_MATRIX * vec4(normalize(tan_w * p.x + bin_w * p.y + nw * p.z), 0.0)).xyz);
		}
		// Schmutz nach unten dunkler, ölige Stellen glatter.
		vec2 g_uv = vec2(along, h * 2.5) * grime_scale;
		float grime = texture(grime_texture, g_uv).r;
		float down = 1.0 - smoothstep(0.0, 1.6, h);
		c *= 1.0 - grime_strength * mix(grime, 1.0, down * 0.5);
		rough = clamp(rough - wet_strength * smoothstep(0.62, 0.8, texture(grime_texture, g_uv * 0.37 + 3.1).r), 0.05, 1.0);
		ALBEDO = c;
		ROUGHNESS = rough;
		METALLIC = metallic;
	}
}
