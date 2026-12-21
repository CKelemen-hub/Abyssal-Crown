shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque, blend_mix;

// High-quality dense volumetric anime Vortex Impact Dome:
//   - Uncharged / low charge (charge_level < 0.55): electric cobalt & sky-cyan storm dome
//     with icy-white core, crackling cyan lightning & dark obsidian base.
//   - Fully charged (charge_level -> 1.0): blazing impact corona -> dense electric cyan-blue
//     dome with vivid ionized magenta-pink rim, swirling purple wind at the lower base,
//     pitch-black scorch at the very bottom, and crackling electric purple lightning veins!

uniform vec4 deep_blue : source_color = vec4(0.015, 0.16, 0.72, 1.0);
uniform vec4 electric_cyan : source_color = vec4(0.04, 0.68, 1.0, 1.0);
uniform vec4 icy_white : source_color = vec4(0.88, 0.98, 1.0, 1.0);
uniform vec4 ionized_magenta : source_color = vec4(0.95, 0.14, 0.78, 1.0);
uniform vec4 purple_wind : source_color = vec4(0.58, 0.12, 0.96, 1.0);
uniform vec4 purple_bolt : source_color = vec4(0.84, 0.42, 1.0, 1.0);
uniform vec4 flash_gold : source_color = vec4(1.0, 0.72, 0.38, 1.0);
uniform vec4 pure_white : source_color = vec4(1.0, 1.0, 1.0, 1.0);

uniform float impact_flash : hint_range(0.0, 1.0) = 1.0;
uniform float charge_level : hint_range(0.0, 1.0) = 0.0;
uniform float fade_alpha : hint_range(0.0, 1.0) = 1.0;
uniform float layer_opacity : hint_range(0.1, 1.0) = 0.96;

varying vec3 v_local;

void vertex() {
	v_local = normalize(VERTEX);
}

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise3(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash3(i + vec3(0.0, 0.0, 0.0));
	float n100 = hash3(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash3(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash3(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash3(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash3(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash3(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash3(i + vec3(1.0, 1.0, 1.0));
	return mix(
		mix(mix(n000, n100, f.x), mix(n010, n110, f.x), f.y),
		mix(mix(n001, n101, f.x), mix(n011, n111, f.x), f.y),
		f.z
	);
}

float fbm(vec3 p) {
	float v = 0.0;
	float a = 0.55;
	for (int i = 0; i < 3; i++) {
		v += a * noise3(p);
		p = p * 2.08 + vec3(1.7, 9.2, 4.3);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec3 p = normalize(v_local);
	float t = TIME * (4.2 + impact_flash * 5.0);
	float theta = atan(p.z, p.x);
	float y_h = clamp(p.y, -0.25, 1.0);

	// High-detail turbulent anime wind & plasma FBM
	float cs = cos(t * 0.9);
	float sn = sin(t * 0.9);
	vec3 p_rot = vec3(p.x * cs - p.z * sn, p.y, p.x * sn + p.z * cs);
	float turb = fbm(p_rot * vec3(4.2, 6.5, 4.2) + vec3(0.0, -t * 0.72, 0.0));
	float fine = noise3(p_rot * 14.0 + vec3(t * 0.9, -t * 1.2, 0.0));

	// Anime cel-stepped horizontal swirling wind bands warped by turbulence
	float swirl_val = sin(y_h * 18.0 + theta * 2.0 - t * 1.6 + turb * 4.4);
	float swirl_hi = sin(y_h * 32.0 - theta * 3.0 - t * 2.2 + fine * 2.5);
	float band_raw = clamp(swirl_val * 0.62 + swirl_hi * 0.38, -1.0, 1.0) * 0.5 + 0.5;
	float bands = smoothstep(0.36, 0.66, band_raw) * 0.7 + smoothstep(0.72, 0.86, band_raw) * 0.5;

	// Crackling electric lightning veins racing through the vortex dome
	float bolt_t = floor(TIME * 18.0) * 1.37;
	float bolt_n1 = abs(noise3(p_rot * 9.5 + vec3(bolt_t, -TIME * 4.0, bolt_t * 0.7)) - 0.5);
	float bolt_n2 = abs(noise3(p_rot * 13.0 + vec3(-bolt_t * 0.6, TIME * 3.5, bolt_t)) - 0.5);
	float lightning = (smoothstep(0.048, 0.008, bolt_n1) + smoothstep(0.042, 0.007, bolt_n2) * 0.85)
		* smoothstep(0.45, 0.75, sin(theta * 3.0 + TIME * 9.0 + turb * 5.0) * 0.5 + 0.5);

	// Sharp white crossing energy streaks during impact flash (Image 2)
	float cross_a = pow(clamp(1.0 - abs(sin(theta * 3.0 + y_h * 7.0 - t * 2.5 + turb * 1.4)), 0.0, 1.0), 18.0);
	float cross_b = pow(clamp(1.0 - abs(sin(theta * 2.0 - y_h * 9.0 + t * 2.9 - turb * 1.2)), 0.0, 1.0), 18.0);
	float impact_streaks = (cross_a + cross_b) * (0.20 + impact_flash * 1.55);

	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 2.2);
	float rim_tight = pow(1.0 - ndotv, 4.4);

	float base_glow = smoothstep(0.45, -0.05, y_h) * pow(ndotv, 1.5);
	float center_flare = pow(ndotv, 4.6) * (0.68 + impact_flash * 1.45);

	// Rich saturated cobalt -> electric cyan -> bright cyan-white wind ribbons
	vec3 body_col = mix(deep_blue.rgb * 0.95, electric_cyan.rgb * 1.12, clamp(0.28 + 0.45 * turb + 0.45 * bands, 0.0, 1.0));
	body_col = mix(body_col, icy_white.rgb * 1.38, smoothstep(0.55, 0.95, bands) * 0.48);

	// Charge-gated ionization (0.0 uncharged -> 1.0 full charge)
	float ion = smoothstep(0.55, 0.96, charge_level);
	vec3 rim_primary = mix(electric_cyan.rgb * 1.45, ionized_magenta.rgb * (1.35 + impact_flash * 0.45), ion);
	vec3 rim_hot = mix(icy_white.rgb, mix(ionized_magenta.rgb, flash_gold.rgb, impact_flash * 0.85), ion);

	float rim_zone = smoothstep(0.28, 0.86, fresnel);
	vec3 col = mix(body_col, rim_primary, rim_zone * (0.55 + 0.30 * ion));

	// Swirling purple wind band at the lower rim (blending into pitch-black scorch at the very bottom!)
	float lower_wind_band = smoothstep(0.32, 0.06, y_h) * smoothstep(-0.18, 0.02, y_h) * (0.45 + 0.55 * turb);
	vec3 low_wind_col = mix(deep_blue.rgb * 1.15, purple_wind.rgb * 1.45, 0.35 + 0.65 * ion);
	col = mix(col, low_wind_col, lower_wind_band * 0.62);

	// Pitch-black scorched anime ink band at the very bottom edge
	float bottom_black = smoothstep(0.07, -0.14, y_h);
	col = mix(col, vec3(0.01, 0.006, 0.022), bottom_black * 0.92);

	// Blazing outer corona rim
	col += rim_hot * rim_tight * (1.2 + impact_flash * 1.95);
	col += pure_white.rgb * pow(1.0 - ndotv, 7.2) * (0.72 + impact_flash * 1.95);

	// Focused white-cyan core & ground radiance (kept above the pitch-black bottom rim)
	col += mix(electric_cyan.rgb, pure_white.rgb, 0.78) * base_glow * (1.0 - bottom_black * 0.8) * (0.75 + charge_level * 0.28);
	col += pure_white.rgb * center_flare * (1.18 + impact_flash * 1.65);

	// Crackling purple-violet lightning bolts (and icy-cyan bolts when uncharged)
	vec3 bolt_col = mix(icy_white.rgb, purple_bolt.rgb, 0.55 + 0.45 * ion);
	col += bolt_col * lightning * 2.6 + pure_white.rgb * pow(lightning, 2.0) * 1.8;

	// Crisp crossing anime impact streaks
	col += pure_white.rgb * impact_streaks * 2.0;

	float floor_fade = smoothstep(-0.24, -0.02, y_h);
	float alpha = clamp((0.86 + fresnel * 0.14 + base_glow * 0.10) * layer_opacity, 0.0, 0.98) * floor_fade * fade_alpha;
	if (alpha < 0.015) {
		discard;
	}
	ALBEDO = col;
	ALPHA = alpha;
}
