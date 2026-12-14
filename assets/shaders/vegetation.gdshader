shader_type spatial;
// Hydroponik-Vegetation (P3-11): Blattkarten mit prozeduraler Blattform (Alpha-Scissor), leichtes
// Wiegen im Luftstrom der Lüftung und derselbe Kamera-Cutaway wie bei den Wänden, damit der
// Spieler zwischen hohen Pflanzen sichtbar bleibt. Platzhalter bis zum Mid-Poly-Pflanzen-Asset. # ASSET

render_mode cull_disabled, depth_draw_opaque;

global uniform vec3 player_position;
global uniform float cutaway_strength;
uniform vec4 leaf_color : source_color = vec4(0.22, 0.42, 0.18, 1.0);
uniform vec4 leaf_tip_color : source_color = vec4(0.45, 0.62, 0.25, 1.0);
uniform float roughness = 0.7;
uniform float sway_strength = 0.04;
uniform float sway_speed = 0.8;
uniform float cut_radius = 1.6;
uniform float cut_feather = 0.6;
uniform float min_cut_height = 0.5;
uniform float target_height = 0.9;
uniform float cut_end = 0.985;

varying vec3 world_pos;

float bayer4(vec2 p) {
	ivec2 i = ivec2(mod(p, 4.0));
	int idx = i.x + i.y * 4;
	float m[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[idx] + 0.5) / 16.0;
}

void vertex() {
	// Wiegen: oben stärker als unten (UV.y = 0 oben).
	float h = 1.0 - UV.y;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.x += sin(TIME * sway_speed + wp.x * 1.7 + wp.z) * sway_strength * h;
	VERTEX.z += cos(TIME * sway_speed * 0.8 + wp.z * 1.3) * sway_strength * h;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Blattform: mehrere schmale Blätter pro Karte.
	vec2 uv = UV;
	float strips = 3.0;
	float fx = fract(uv.x * strips) - 0.5;
	float width = 0.42 * sin(clamp(uv.y, 0.0, 1.0) * 3.14159);
	if (abs(fx) > width) {
		discard;
	}
	if (cutaway_strength > 0.5 && world_pos.y - player_position.y > min_cut_height) {
		vec3 cam = CAMERA_POSITION_WORLD;
		vec3 target = player_position + vec3(0.0, target_height, 0.0);
		vec3 seg = target - cam;
		float t = clamp(dot(world_pos - cam, seg) / max(dot(seg, seg), 0.0001), 0.0, 1.0);
		float d = length(world_pos - (cam + seg * t));
		if (t < cut_end) {
			float fade = smoothstep(cut_radius, cut_radius - cut_feather, d);
			if (fade > bayer4(FRAGCOORD.xy)) {
				discard;
			}
		}
	}
	ALBEDO = mix(leaf_tip_color.rgb, leaf_color.rgb, uv.y) * (0.8 + 0.2 * abs(fx) / max(width, 0.01));
	ROUGHNESS = roughness;
	BACKLIGHT = leaf_color.rgb * 0.3;
}
