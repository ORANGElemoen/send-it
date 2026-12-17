shader_type spatial;
// Paints the UAL mannequin as clothes by bone: each vertex takes the colour of
// the zone (skin, top, sleeve, glove, ...) of the bone that moves it most.
// Zones and colours are set by ClimberDresser from a ClimberLook.

uniform int bone_zone[64];
// Linear colours (ClimberDresser converts from sRGB).
uniform vec3 zone_color[10];
uniform float roughness_value : hint_range(0.0, 1.0) = 0.85;
uniform float rim_amount : hint_range(0.0, 1.0) = 0.2;

varying vec3 v_color;

void vertex() {
	uvec4 bi = BONE_INDICES;
	vec4 bw = BONE_WEIGHTS;
	uint best = bi.x;
	float best_w = bw.x;
	if (bw.y > best_w) { best = bi.y; best_w = bw.y; }
	if (bw.z > best_w) { best = bi.z; best_w = bw.z; }
	if (bw.w > best_w) { best = bi.w; best_w = bw.w; }
	int zone = bone_zone[clamp(int(best), 0, 63)];
	v_color = zone_color[clamp(zone, 0, 9)];
}

void fragment() {
	ALBEDO = v_color;
	ROUGHNESS = roughness_value;
	RIM = rim_amount;
	RIM_TINT = 0.6;
}
