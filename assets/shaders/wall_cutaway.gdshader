shader_type spatial;
// Wand/Tür/Spind mit Kamera-Cutaway und optionalen Sci-Fi-Kit-Texturen (welt-projiziert): Fragmente zwischen Kamera und Spieler werden
// (mit gerastertem Rand) entfernt, damit der Spieler immer sichtbar ist.

render_mode cull_disabled;

global uniform vec3 player_position;
// 1 = Cutaway an (Draufsicht), 0 = aus (Ego-Ansicht aus dem Spind).
global uniform float cutaway_strength;
uniform vec4 albedo : source_color = vec4(0.32, 0.33, 0.35, 1.0);
uniform float roughness = 0.85;
uniform float cut_radius = 2.6;
uniform float cut_feather = 0.9;
uniform float min_cut_height = 0.35;
uniform bool cutaway_enabled = true;
// Wände auf der Kameraseite des Spielers werden bis auf diese Höhe abgeschnitten ("Stummel").
uniform float stub_height = 0.45;
uniform float stub_margin = 0.7;
// Höhe über dem Spielerursprung, auf die die Schnittlinie zielt (Brusthöhe).
uniform float target_height = 0.9;
// Schnitt endet kurz vor dem Spieler (Anteil der Strecke Kamera-Spieler).
uniform float cut_end = 0.985;
uniform float metallic = 0.2;
// Helligkeit der Innenflächen.
uniform float inner_shade = 0.25;
// Texturen aus dem Sci-Fi Starter Kit (Creepy Cat). Ohne Texturen bleibt die Graubox-Farbe.
uniform bool use_textures = false;
uniform sampler2D albedo_texture : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
// Unity-Packung: R = Metallic, A = Glätte (Smoothness).
uniform sampler2D metal_texture : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
// G-Kanal = Umgebungsverdeckung.
uniform sampler2D ao_texture : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D emission_texture : source_color, hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float emission_energy = 0.0;
// Texturwiederholungen pro Meter.
uniform float uv_scale = 0.5;
uniform float metallic_scale = 0.6;
// Für bewegte Teile (Türblatt): UV aus der lokalen Mesh-Position statt aus der Welt,
// damit die Textur mitfährt. uv = lokal.xy * local_uv_scale + local_uv_offset.
uniform bool use_local_uv = false;
uniform vec2 local_uv_scale = vec2(0.5, -0.5);
uniform vec2 local_uv_offset = vec2(0.5, 0.5);

// Ruhige, prozedurale Wandplatten (statt der unruhigen Kit-Atlas-Texturen):
// große Platten mit feinen Fugen, leichte Farbabweichung je Platte, dunkler Sockel,
// eine schmale Akzentlinie und großflächiger Schmutz aus einer Rauschtextur.
uniform bool use_panels = false;
// Plattenbreite (entlang der Wand) und -höhe in Metern.
uniform vec2 panel_size = vec2(2.0, 1.3);
uniform float seam_width = 0.018;
uniform float seam_shade = 0.45;
// Helligkeitsabweichung je Platte (bricht die Wiederholung).
uniform float panel_variation = 0.12;
uniform float base_band_height = 0.32;
uniform float base_band_shade = 0.55;
uniform vec4 stripe_color : source_color = vec4(0.45, 0.32, 0.12, 1.0);
uniform float stripe_height = 1.15;
uniform float stripe_width = 0.05;
uniform sampler2D grime_texture : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float grime_scale = 0.18;
uniform float grime_strength = 0.45;
// Wandkronen (Oberseite) sind von oben sichtbar und bleiben dunkel.
uniform float top_shade = 0.35;

// Forschungsschiff-Look: saubere, helle Laborplatten mit Leuchtband; ein schiefgegangenes
// Bio-Experiment zeigt sich nur stellenweise als organischer Befall (Adern, Feuchte, Verfärbung).
uniform bool use_biotech = false;
uniform vec4 lab_panel_color : source_color = vec4(0.62, 0.66, 0.68, 1.0);
// Art Direction 3.2: Lichtband in neutral-warm statt Türkis.
uniform vec4 lab_light_color : source_color = vec4(1.0, 0.85, 0.66, 1.0);
uniform float lab_light_height = 2.05;
uniform float lab_light_width = 0.04;
uniform float lab_light_energy = 1.4;
uniform vec4 bio_hull_color : source_color = vec4(0.16, 0.2, 0.17, 1.0);
// Art Direction 3.2: Befall-Adern in gedämpftem Rot (Gefahr) statt Grün/Türkis.
uniform vec4 bio_vein_color : source_color = vec4(0.6, 0.09, 0.05, 1.0);
uniform float bio_vein_energy = 0.45;
uniform float bio_vein_width = 0.03;
uniform float bio_noise_scale = 0.16;
uniform float bio_pulse_speed = 0.9;
// Befall: Schwelle des großflächigen Rauschens (höher = weniger Befall) und Maßstab der Flecken.
uniform float infest_threshold = 0.66;
uniform float infest_scale = 0.05;
// Befall kriecht vom Boden hoch: oberhalb dieser Höhe nimmt er ab.
uniform float infest_height = 1.6;

varying vec3 world_pos;
varying vec3 world_normal;
varying vec3 local_pos;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// Plattenfarbe an einer Wandstelle; along = Koordinate entlang der Wand.
vec3 panel_albedo(vec3 base, float along, float height, float side) {
	vec2 cell = floor(vec2(along / panel_size.x, height / panel_size.y));
	vec2 local = vec2(along, height) - cell * panel_size;
	float seam = step(local.x, seam_width) + step(panel_size.x - seam_width, local.x)
		+ step(local.y, seam_width) + step(panel_size.y - seam_width, local.y);
	vec3 c = base * (1.0 + (hash12(cell + side * 17.0) - 0.5) * 2.0 * panel_variation);
	c = mix(c, c * seam_shade, clamp(seam, 0.0, 1.0));
	c *= height < base_band_height ? base_band_shade : 1.0;
	float stripe = step(abs(height - stripe_height), stripe_width * 0.5);
	c = mix(c, stripe_color.rgb, stripe * stripe_color.a);
	// Schmutz: dunkler nach unten, großflächig über die Rauschtextur.
	float grime = texture(grime_texture, vec2(along, height * 2.5) * grime_scale).r;
	float down = 1.0 - smoothstep(0.0, 1.8, height);
	c *= 1.0 - grime_strength * mix(grime, 1.0, down * 0.5);
	return c;
}

// 4x4-Bayer-Matrix für den gerasterten Übergang am Schnittrand.
float bayer4(vec2 p) {
	ivec2 i = ivec2(mod(p, 4.0));
	int idx = i.x + i.y * 4;
	float m[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[idx] + 0.5) / 16.0;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	local_pos = VERTEX;
}

void fragment() {
	bool cut = cutaway_enabled && cutaway_strength > 0.5;
	// Höhen relativ zum Deck des Spielers (Schiff mit mehreren Decks, P3-02).
	float rel_y = world_pos.y - player_position.y;
	if (cut && rel_y > stub_height && world_pos.z > player_position.z + stub_margin) {
		discard;
	}
	if (cut && rel_y > min_cut_height) {
		vec3 cam = CAMERA_POSITION_WORLD;
		vec3 target = player_position + vec3(0.0, target_height, 0.0);
		vec3 seg = target - cam;
		float t = clamp(dot(world_pos - cam, seg) / max(dot(seg, seg), 0.0001), 0.0, 1.0);
		float d = length(world_pos - (cam + seg * t));
		// Nur abschneiden, was vor dem Spieler liegt (zur Kamera hin).
		if (t < cut_end) {
			float fade = smoothstep(cut_radius, cut_radius - cut_feather, d);
			if (fade > bayer4(FRAGCOORD.xy)) {
				discard;
			}
		}
	}
	vec3 base = albedo.rgb;
	vec3 bio_emission = vec3(0.0);
	float rough = roughness;
	float metal = metallic;
	if (use_biotech) {
		vec3 n = abs(world_normal);
		if (n.y > max(n.x, n.z)) {
			base = lab_panel_color.rgb * top_shade;
		} else {
			float along = n.x > n.z ? world_pos.z : world_pos.x;
			float side = n.x > n.z ? floor(world_pos.x) : floor(world_pos.z);
			vec2 uvw = vec2(along, world_pos.y);
			base = panel_albedo(lab_panel_color.rgb, along, world_pos.y, side);
			rough = 0.45;
			metal = 0.3;
			// Leuchtband (sauberes Labor).
			float band = 1.0 - smoothstep(lab_light_width * 0.5, lab_light_width, abs(world_pos.y - lab_light_height));
			// Befall-Maske: einzelne Flecken, vom Boden her.
			float blob = texture(grime_texture, uvw * infest_scale + vec2(side * 0.37, 0.0)).r;
			float rise = 1.0 - smoothstep(infest_height * 0.5, infest_height, world_pos.y);
			float infest = smoothstep(infest_threshold, infest_threshold + 0.12, blob + rise * 0.18 - 0.09);
			float field = texture(grime_texture, uvw * bio_noise_scale + blob * 0.4).r;
			float vein = (1.0 - smoothstep(0.0, bio_vein_width, abs(field - 0.5))) * infest;
			float pulse = 0.55 + 0.45 * sin(TIME * bio_pulse_speed + field * 12.0);
			base = mix(base, bio_hull_color.rgb * (0.7 + 0.6 * field), infest * 0.85);
			rough = mix(rough, 0.15, infest);
			// Befallene Leuchtbänder sind ausgefallen.
			bio_emission = lab_light_color.rgb * band * lab_light_energy * (1.0 - infest);
			bio_emission += bio_vein_color.rgb * vein * pulse * bio_vein_energy;
		}
	} else if (use_panels) {
		vec3 n = abs(world_normal);
		if (n.y > max(n.x, n.z)) {
			base = albedo.rgb * top_shade;
		} else {
			float along = n.x > n.z ? world_pos.z : world_pos.x;
			float side = n.x > n.z ? floor(world_pos.x) : floor(world_pos.z);
			base = panel_albedo(albedo.rgb, along, world_pos.y, side);
		}
	} else if (use_textures) {
		// Projektion je nach Flächenausrichtung (Boxen sind achsenparallel).
		vec3 n = abs(world_normal);
		vec2 uv = n.y > max(n.x, n.z) ? world_pos.xz : (n.x > n.z ? world_pos.zy : world_pos.xy);
		uv = vec2(uv.x, -uv.y) * uv_scale;
		if (use_local_uv) {
			uv = local_pos.xy * local_uv_scale + local_uv_offset;
		}
		base = texture(albedo_texture, uv).rgb * albedo.rgb;
		vec4 m = texture(metal_texture, uv);
		metal = m.r * metallic_scale;
		rough = 1.0 - m.a;
		AO = texture(ao_texture, uv).g;
		EMISSION = texture(emission_texture, uv).rgb * emission_energy;
	}
	// Innenflächen (sichtbar, wo eine Wand aufgeschnitten ist) werden dunkel gezeichnet.
	ALBEDO = FRONT_FACING ? base : base * inner_shade;
	EMISSION += FRONT_FACING ? bio_emission : vec3(0.0);
	ROUGHNESS = rough;
	METALLIC = metal;
}
