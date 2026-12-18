// VERTEX signature lighting, shared by the rock and terrain shaders.
// look_toon is driven by the Look autoload: 0 = plain Godot lighting (Look "Off"),
// 1 = the full VERTEX look (stepped light, warm rim, layered strata).
global uniform float look_toon;

// Three soft steps of sun light (shade / half light / full light) instead of a smooth falloff.
float vtx_ramp(float nl) {
	float soft = clamp(nl, 0.0, 1.0);
	// A floor of light in the shade keeps shadowed walls readable instead of crushed.
	float stepped = 0.16 + (smoothstep(-0.10, 0.22, nl) * 0.40 + smoothstep(0.30, 0.72, nl) * 0.44);
	return mix(soft, stepped, look_toon * 0.85);
}

// Warm edge light, strongest on faces turned away from the camera.
vec3 vtx_rim(vec3 normal, vec3 view, vec3 col, float amount) {
	float f = pow(1.0 - clamp(dot(normal, view), 0.0, 1.0), 3.0);
	return col * f * amount * look_toon;
}

// Horizontal layers of the canyon wall: thin darker, redder bands that wobble with position.
float vtx_strata(vec3 wpos) {
	float wob = sin(wpos.x * 0.21 + wpos.z * 0.17) * 1.6 + sin(wpos.x * 0.07 - wpos.z * 0.11) * 2.0;
	float s = sin(wpos.y * 0.85 + wob);
	float s2 = sin(wpos.y * 0.23 + wob * 0.4);
	return smoothstep(0.62, 0.95, s) * 0.6 + smoothstep(0.5, 0.95, s2) * 0.4;
}

float vtx_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vtx_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(vtx_hash(i), vtx_hash(i + vec2(1.0, 0.0)), f.x), mix(vtx_hash(i + vec2(0.0, 1.0)), vtx_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Desert varnish: dark brown streaks and patches that run down the wall, like the
// real Red Rock sandstone. x is the sideways position, stretched tall.
float vtx_varnish(vec3 wpos) {
	float side = wpos.x * 0.8 + wpos.z * 0.8;
	float n = vtx_noise(vec2(side * 1.1, wpos.y * 0.16)) * 0.6 + vtx_noise(vec2(side * 3.3, wpos.y * 0.45)) * 0.4;
	return smoothstep(0.52, 0.72, n);
}

// Pale streaks and cross-bedding: faint lighter wavy bands.
float vtx_pale(vec3 wpos) {
	float side = wpos.x * 0.5 + wpos.z * 0.5;
	float n = vtx_noise(vec2(side * 0.35, wpos.y * 1.6 + side * 0.25));
	return smoothstep(0.62, 0.8, n);
}

// Colour multiplier for steep rock from varnish, pale streaks and strata.
vec3 vtx_rock_tone(vec3 wpos, float steep, float amount) {
	float v = vtx_varnish(wpos) * 0.7;
	float p = vtx_pale(wpos) * (1.0 - v) * 0.5;
	vec3 t = mix(vec3(1.0), vec3(0.34, 0.2, 0.17), v * steep * amount);
	return mix(t, t * vec3(1.14, 1.06, 0.95), p * steep * amount);
}
