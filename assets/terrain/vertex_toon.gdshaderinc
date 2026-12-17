// VERTEX signature lighting, shared by the rock and terrain shaders.
// look_toon is driven by the Look autoload: 0 = plain Godot lighting (Look "Off"),
// 1 = the full VERTEX look (stepped light, warm rim, layered strata).
global uniform float look_toon;

// Three soft steps of sun light (shade / half light / full light) instead of a smooth falloff.
float vtx_ramp(float nl) {
	float soft = clamp(nl, 0.0, 1.0);
	float stepped = smoothstep(-0.02, 0.14, nl) * 0.42 + smoothstep(0.38, 0.62, nl) * 0.58;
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
