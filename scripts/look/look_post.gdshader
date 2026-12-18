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
// Signature palette: remaps light levels onto the VERTEX ramp (plum, crimson, burnt orange,
// apricot, cream) so every asset ends up in the same colour family. Greens, teals and
// other cool accents are left alone so the gear and plants still pop.
uniform float palette = 0.0;      // 0 = off, 1 = fully remapped
uniform vec3 ramp0 : source_color = vec3(0.22, 0.10, 0.27);
uniform vec3 ramp1 : source_color = vec3(0.50, 0.19, 0.30);
uniform vec3 ramp2 : source_color = vec3(0.72, 0.22, 0.17);
uniform vec3 ramp3 : source_color = vec3(0.95, 0.49, 0.20);
uniform vec3 ramp4 : source_color = vec3(1.0, 0.77, 0.48);
uniform vec3 ramp5 : source_color = vec3(1.0, 0.94, 0.82);
uniform vec2 sun_uv = vec2(0.5, 0.2);  // where the sun is on screen (set by Look)
uniform float sun_glow = 0.0;     // 0 = no sun halo
uniform float grain = 0.0;        // fine paper grain

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

vec3 ramp(float t) {
	t = clamp(t, 0.0, 1.0) * 5.0;
	vec3 c = mix(ramp0, ramp1, smoothstep(0.0, 1.0, t));
	c = mix(c, ramp2, smoothstep(1.0, 2.0, t));
	c = mix(c, ramp3, smoothstep(2.0, 3.0, t));
	c = mix(c, ramp4, smoothstep(3.0, 4.0, t));
	return mix(c, ramp5, smoothstep(4.0, 5.0, t));
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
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

	// Palette remap: warm pixels (rock, sand, light) follow the ramp, cool ones keep their colour.
	if (palette > 0.001) {
		float warm = smoothstep(0.02, 0.14, c.r - c.g) * smoothstep(0.0, 0.08, c.r - c.b);
		float neutral = (1.0 - smoothstep(0.02, 0.09, max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b)))) * 0.6;
		c = mix(c, ramp(luma(c) * 1.2 + 0.04), palette * max(warm, neutral));
	}

	// Split-tone: violet in the shadows, golden in the lights, like the artwork.
	l = luma(c);
	vec3 tone = mix(shadow_tint, light_tint, smoothstep(0.05, 0.6, l));
	tone /= max(luma(tone), 0.001);  // tint only shifts colour, never brightness
	c = mix(c, c * tone, tint_strength);

	// Warm bleed from bright areas (cheap fake of the glowing sun light).
	c += light_tint * glow_warm * smoothstep(0.7, 1.0, l) * 0.12;

	// Sun halo: a wide soft glow around the sun, like the glowing sun in the concept art.
	if (sun_glow > 0.001) {
		vec2 dv = (uv - sun_uv) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
		float d = length(dv);
		c += light_tint * sun_glow * (exp(-d * 5.0) * 0.18 + exp(-d * 18.0) * 0.25);
	}

	// Contrast S-curve and saturation.
	c = mix(c, c * c * (3.0 - 2.0 * c), clamp(contrast - 1.0, 0.0, 1.0) * 4.0);
	l = luma(c);
	c = mix(vec3(l), c, saturation);

	// Vignette.
	vec2 q = uv - 0.5;
	float v = smoothstep(0.85, 0.25, length(q * vec2(1.0, 0.9)));
	c *= mix(1.0 - vignette, 1.0, v);

	if (grain > 0.0) {
		c += (hash(floor(FRAGCOORD.xy)) - 0.5) * grain;
	}
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
