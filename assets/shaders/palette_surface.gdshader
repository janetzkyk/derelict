shader_type spatial;
// Kitbash-Materialien auf die Palette der Art Direction umgestellt (Abschnitt 3.4):
// Albedo entsättigt und in den Farbton eines Grundmaterials gefärbt (Helligkeit bleibt),
// Albedo begrenzt auf #1A1A1A..#C8C8C8, Leuchtflächen nur noch in einer Signalfarbe.
// Die Kanäle der Rauheit/Metall/AO-Texturen werden wie beim StandardMaterial3D über Masken gewählt.

global uniform vec4 signal_amber;
global uniform vec4 signal_neutral_warm;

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

void fragment() {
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
