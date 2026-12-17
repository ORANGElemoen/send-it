shader_type canvas_item;
render_mode unshaded;
// VERTEX "artwork look": one full-screen pass that grades the finished 3D picture
// toward the concept art (glowing orange light, violet shadows, rich colour),
// with optional flat colour bands and soft ink edges (like the logo's facets).
// Costs one screen read plus 4 more only when outlines are on.

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float saturation = 1.15;
uniform float contrast = 1.08;
uniform float exposure = 1.0;
uniform vec3 shadow_tint : source_color = vec3(0.55, 0.38, 0.70);
uniform vec3 light_tint : source_color = vec3(1.0, 0.80, 0.52);
uniform float tint_strength = 0.30;
uniform float vignette = 0.30;
uniform float bands = 0.0;        // 0 = off, else number of light steps
uniform float band_mix = 0.6;     // how hard the bands bite
uniform float outline = 0.0;      // 0 = off
uniform float outline_width = 1.0;
uniform float outline_threshold = 0.10;
uniform vec3 outline_color : source_color = vec3(0.30, 0.10, 0.05);
uniform float glow_warm = 0.0;    // extra orange bleed from bright areas

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 c = texture(screen_tex, uv).rgb * exposure;
	float l = luma(c);

	// Colour bands: snap the light level to steps, softly, so shapes read flat and graphic.
	if (bands > 0.5) {
		float q = floor(l * bands + 0.5) / bands;
		float ratio = (q + 0.04) / (l + 0.04);
		c *= mix(1.0, ratio, band_mix);
	}

	// Soft ink edges from changes in brightness.
	if (outline > 0.001) {
		vec2 px = SCREEN_PIXEL_SIZE * outline_width;
		float a = luma(texture(screen_tex, uv + vec2(px.x, 0.0)).rgb);
		float b = luma(texture(screen_tex, uv - vec2(px.x, 0.0)).rgb);
		float d = luma(texture(screen_tex, uv + vec2(0.0, px.y)).rgb);
		float e = luma(texture(screen_tex, uv - vec2(0.0, px.y)).rgb);
		float g = abs(a - b) + abs(d - e);
		float edge = smoothstep(outline_threshold, outline_threshold * 2.5, g);
		c = mix(c, c * outline_color * 1.6, edge * outline);
	}

	// Split-tone: violet in the shadows, golden in the lights, like the artwork.
	l = luma(c);
	vec3 tone = mix(shadow_tint, light_tint, smoothstep(0.05, 0.6, l));
	tone /= max(luma(tone), 0.001);  // tint only shifts colour, never brightness
	c = mix(c, c * tone, tint_strength);

	// Warm bleed from bright areas (cheap fake of the glowing sun light).
	c += light_tint * glow_warm * smoothstep(0.7, 1.0, l) * 0.12;

	// Contrast S-curve and saturation.
	c = mix(c, c * c * (3.0 - 2.0 * c), clamp(contrast - 1.0, 0.0, 1.0) * 4.0);
	l = luma(c);
	c = mix(vec3(l), c, saturation);

	// Vignette.
	vec2 q = uv - 0.5;
	float v = smoothstep(0.85, 0.25, length(q * vec2(1.0, 0.9)));
	c *= mix(1.0 - vignette, 1.0, v);

	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
