shader_type spatial;
// VERTEX look for things you carry or meet: pickups, gear, held items.
// Same lighting as the rock (stepped sun light, warm rim, see vertex_toon.gdshaderinc);
// Look "Off" turns it back into plain lit colour. Metal is faked: a darker, cooler body
// with a brighter rim, because nothing in the game is shiny.
#include "res://assets/terrain/vertex_toon.gdshaderinc"

uniform vec4 albedo : source_color = vec4(1.0);
uniform float metal : hint_range(0.0, 1.0) = 0.0;
uniform float glow : hint_range(0.0, 8.0) = 0.0;
uniform float rim_strength : hint_range(0.0, 2.0) = 0.7;
uniform vec3 rim_color : source_color = vec3(1.0, 0.72, 0.42);

void fragment() {
	vec3 c = albedo.rgb;
	// Dull cool metal: pull toward a violet-grey and darken a little.
	c = mix(c, c * vec3(0.78, 0.8, 0.92), metal);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = vtx_rim(NORMAL, VIEW, rim_color, rim_strength * (0.35 + metal * 0.5)) + albedo.rgb * glow;
}

void light() {
	float r = vtx_ramp(dot(NORMAL, LIGHT));
	// Shade is violet, never black: lift the unlit side with the style guide's wine/plum.
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * r / PI + vec3(0.30, 0.15, 0.36) * (1.0 - r) * look_toon / PI;
}
