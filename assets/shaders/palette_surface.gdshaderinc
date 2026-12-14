// Gemeinsamer Teil von palette_surface.gdshader und palette_surface_cut.gdshader.
global uniform vec4 signal_amber;
global uniform vec4 signal_neutral_warm;
#ifdef CUTAWAY
global uniform vec3 cutaway_origin;
global uniform float cutaway_strength;
global uniform vec4 cut_cap_color;
#endif

uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 albedo_color : source_color = vec4(1.0);
// Zielfarbe (Grundmaterial aus der Palette) und wie stark sie den Farbton bestimmt.
uniform vec4 tint : source_color = vec4(0.29, 0.33, 0.38, 1.0);
uniform float tint_strength : hint_range(0.0, 1.0) = 0.8;
uniform float desaturate : hint_range(0.0, 1.0) = 0.85;
// Grenzen der Albedo (linear): #1A1A1A und #C8C8C8.
uniform float albedo_min = 0.0103;
uniform float albedo_max = 0.578;
uniform bool use_normal = false;
uniform sampler2D normal_tex : hint_roughness_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float normal_scale = 1.0;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 rough_mask = vec4(1.0, 0.0, 0.0, 0.0);
uniform float roughness = 0.6;
uniform sampler2D metal_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 metal_mask = vec4(1.0, 0.0, 0.0, 0.0);
uniform float metallic = 0.0;
uniform bool use_ao = false;
uniform sampler2D ao_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 ao_mask = vec4(1.0, 0.0, 0.0, 0.0);
// Leuchten: 0 = aus, 1 = Bernstein (Bedienung), 2 = neutral-warm (Lampe).
uniform int emission_signal = 0;
uniform bool use_emission_tex = false;
uniform sampler2D emission_tex : source_color, hint_default_black, filter_linear_mipmap, repeat_enable;
uniform float emission_energy = 0.0;

#ifdef CUTAWAY
// Cutaway (nur Wandverkleidung), Werte wie in ship_surface.gdshader.
uniform float cut_height = 1.1;
uniform float wall_top = 2.6;
uniform float cut_radius = 2.6;
uniform float cut_feather = 0.9;
uniform float target_height = 0.9;
uniform float cut_end = 0.985;
uniform float stub_margin = 0.7;
uniform float stub_ramp = 0.6;
#endif

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
#ifdef CUTAWAY
	if (cutaway_strength > 0.5) {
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
#ifdef CUT_DISCARD_BACK
		discard;
#endif
		ALBEDO = vec3(0.0);
		SPECULAR = 0.0;
		ROUGHNESS = 1.0;
		EMISSION = cut_cap_color.rgb;
	} else
#endif
	{
		vec3 c = texture(albedo_tex, UV).rgb * albedo_color.rgb;
		float lum = dot(c, vec3(0.2126, 0.7152, 0.0722));
		vec3 gray = mix(c, vec3(lum), desaturate);
		float tint_lum = max(dot(tint.rgb, vec3(0.2126, 0.7152, 0.0722)), 0.001);
		vec3 tinted = tint.rgb * (lum / tint_lum);
		c = mix(gray, tinted, tint_strength);
		ALBEDO = clamp(c, vec3(albedo_min), vec3(albedo_max));
		ROUGHNESS = roughness * dot(texture(rough_tex, UV), rough_mask);
		METALLIC = metallic * dot(texture(metal_tex, UV), metal_mask);
		if (use_normal) {
			NORMAL_MAP = texture(normal_tex, UV).rgb;
			NORMAL_MAP_DEPTH = normal_scale;
		}
		if (use_ao) {
			AO = dot(texture(ao_tex, UV), ao_mask);
		}
		if (emission_signal > 0) {
			vec3 signal_color = emission_signal == 1 ? signal_amber.rgb : signal_neutral_warm.rgb;
			float strength = use_emission_tex ? dot(texture(emission_tex, UV).rgb, vec3(0.333)) : 1.0;
			EMISSION = signal_color * strength * emission_energy;
		}
	}
}
