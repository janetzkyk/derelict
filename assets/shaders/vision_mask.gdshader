shader_type canvas_item;
// Drei-Zonen-Sicht (Art Direction 5.2, AP-04):
//  A/B: innerhalb der Sichtfläche bleibt das Bild unverändert (Taschenlampe = Zone A).
//  C:   außerhalb wird auf ca. 12 % Helligkeit abgedunkelt und stark entsättigt; Wände und
//       Böden bleiben schemenhaft. Übergang B→C weich über ca. 7° am Kegelrand.
// `mask` ist die (weiße) Sichtfläche mit Sichtlinie (Polygon2D in einem SubViewport). Die
// weiche Winkelkante kommt aus der Bodenprojektion jedes Pixels (Kamera-Ebene, siehe
// VisionCone._update_shader_view).

uniform sampler2D mask : filter_linear, repeat_disable;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec2 texel = vec2(0.002, 0.003);
uniform float blur_step = 1.6;
// Zone C: Resthelligkeit und Restsättigung.
uniform float outside_brightness = 0.12;
uniform float outside_saturation = 0.15;
// Winkelkante: Kamera, Ebene in 1 m Tiefe (Ursprung + Achsen für UV x/y), Spieler, Blickrichtung.
uniform bool angular_enabled = false;
uniform vec3 cam_origin;
uniform vec3 plane_origin;
uniform vec3 plane_dx;
uniform vec3 plane_dy;
uniform float floor_height = 0.0;
uniform vec2 player_xz;
uniform vec2 look_dir = vec2(0.0, -1.0);
uniform float half_angle = 0.8727;
uniform float soft_angle = 0.1222;
uniform float near_radius = 1.4;
uniform float near_soft = 0.4;

float angular(vec2 uv) {
	vec3 ray = plane_origin + plane_dx * uv.x + plane_dy * uv.y - cam_origin;
	if (ray.y > -0.0001) {
		return 0.0;
	}
	float t = (floor_height - cam_origin.y) / ray.y;
	vec2 d = (cam_origin + ray * t).xz - player_xz;
	float dist = length(d);
	float near = 1.0 - smoothstep(near_radius - near_soft, near_radius, dist);
	float ang = acos(clamp(dot(d / max(dist, 0.0001), look_dir), -1.0, 1.0));
	float cone = 1.0 - smoothstep(half_angle - soft_angle * 0.5, half_angle + soft_angle * 0.5, ang);
	return max(cone, near);
}

void fragment() {
	float m = 0.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			m += texture(mask, UV + vec2(float(x), float(y)) * texel * blur_step).r;
		}
	}
	m /= 9.0;
	if (angular_enabled) {
		m *= angular(UV);
	}
	vec3 scene = textureLod(screen_tex, SCREEN_UV, 0.0).rgb;
	float lum = dot(scene, vec3(0.2126, 0.7152, 0.0722));
	vec3 dim = mix(vec3(lum), scene, outside_saturation) * outside_brightness;
	COLOR = vec4(mix(dim, scene, m), 1.0);
}
