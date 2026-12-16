shader_type sky;
// The hazy panorama by day, tinted warm at dawn and dusk, and a starry sky
// with a moon at night. DayNight drives the uniforms.
uniform sampler2D pano : source_color, filter_linear_mipmap, repeat_enable;
uniform float pano_energy = 0.9;
uniform float day_amount = 1.0;
uniform float twilight = 0.0;
uniform float stars = 0.0;
uniform float moon_amount = 0.0;
uniform vec3 moon_dir = vec3(0.0, 0.6, 0.8);
uniform vec3 night_top : source_color = vec3(0.012, 0.02, 0.06);
uniform vec3 night_horizon : source_color = vec3(0.05, 0.07, 0.16);

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	vec2 st = vec2(atan(dir.x, -dir.z), acos(clamp(dir.y, -1.0, 1.0)));
	if (st.x < 0.0) st.x += TAU;
	st *= vec2(1.0 / TAU, 1.0 / PI);
	vec3 day = texture(pano, st).rgb * pano_energy;
	// Dawn and dusk push the haze toward orange and a little darker.
	day = mix(day, day * vec3(1.15, 0.7, 0.5), twilight * 0.6);
	vec3 col = day * (0.12 + 0.88 * day_amount);

	// Night sky: dark blue, lighter at the horizon.
	float up = clamp(dir.y, 0.0, 1.0);
	vec3 night_col = mix(night_horizon, night_top, pow(up, 0.5));
	float below = smoothstep(0.0, -0.3, dir.y);
	night_col = mix(night_col, night_horizon * 0.4, below);
	// Stars: a hash on a 3D grid, a few brighter than the rest, twinkling.
	vec3 g = dir * 160.0;
	vec3 cell = floor(g);
	float h = hash13(cell);
	float d = length(fract(g) - 0.5);
	float star = step(0.975, h) * smoothstep(0.32, 0.0, d);
	star *= 0.6 + 0.4 * sin(TIME * (1.0 + h * 3.0) + h * 60.0);
	star *= smoothstep(0.0, 0.25, dir.y);
	night_col += vec3(0.85, 0.9, 1.0) * star * stars * (0.5 + 2.5 * step(0.995, h));
	// Moon: a soft disc with a halo.
	float md = dot(dir, normalize(moon_dir));
	float disc = smoothstep(0.9993, 0.9996, md);
	float halo = pow(max(md, 0.0), 220.0) * 0.35;
	night_col += (vec3(1.0, 0.97, 0.88) * disc * 1.6 + vec3(0.5, 0.6, 0.9) * halo) * moon_amount;

	// Hide the stars behind clouds of the day panorama as it fades.
	COLOR = mix(night_col, col, day_amount * 0.92 + 0.0) + col * (1.0 - day_amount) * 0.25;
}
