shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque, blend_mix;

// High-quality dense electric azure-cyan energy sphere (Image 4):
// Turbulent swirling wind plasma + crisp multi-axis white-cyan Rasengan filaments.
// Pure electric cyan-blue while building; ionized magenta edge only near full charge.

uniform vec4 deep_blue : source_color = vec4(0.015, 0.20, 0.82, 1.0);
uniform vec4 bright_cyan : source_color = vec4(0.08, 0.74, 1.0, 1.0);
uniform vec4 hot_white : source_color = vec4(0.94, 0.99, 1.0, 1.0);
uniform vec4 charge_magenta : source_color = vec4(1.0, 0.22, 0.84, 1.0);
uniform float charge_level : hint_range(0.0, 1.0) = 0.0;
uniform float fade_alpha : hint_range(0.0, 1.0) = 1.0;

varying vec3 v_local_pos;

void vertex() {
	v_local_pos = normalize(VERTEX);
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

float filament_layer(vec3 p, float t, float freq_a, float freq_b, float sharpness, float warp) {
	float theta = atan(p.z, p.x);
	float phi = asin(clamp(p.y, -1.0, 1.0));
	float w1 = sin(theta * freq_a + phi * freq_b - t + warp * 2.2);
	float w2 = sin(theta * (freq_a * 0.7) - phi * (freq_b * 1.3) + t * 1.25 - warp * 1.6);
	float ridge = 1.0 - abs(w1 * 0.65 + w2 * 0.35);
	return pow(clamp(ridge, 0.0, 1.0), sharpness);
}

void fragment() {
	float t = TIME * (5.5 + charge_level * 4.5);
	vec3 p = normalize(v_local_pos);
	float turb = noise3(p * 4.5 + vec3(0.0, -t * 0.45, t * 0.35)) * 0.65
		+ noise3(p * 9.0 + vec3(t * 0.5, 0.0, -t * 0.4)) * 0.35;

	vec3 p1 = vec3(p.x, p.y * 0.866 - p.z * 0.5, p.y * 0.5 + p.z * 0.866);
	vec3 p2 = vec3(p.x * 0.707 - p.y * 0.707, p.x * 0.707 + p.y * 0.707, p.z);
	vec3 p3 = vec3(p.z * 0.8 - p.x * 0.6, p.y, p.z * 0.6 + p.x * 0.8);

	float f1 = filament_layer(p1, t * 1.15, 3.0, 5.0, 10.5, turb);
	float f2 = filament_layer(p2, -t * 1.45, 4.0, 6.0, 11.5, turb);
	float f3 = filament_layer(p3, t * 1.85, 2.0, 8.0, 12.0, turb);
	float filaments = clamp(f1 + f2 * 0.9 + f3 * 0.75, 0.0, 1.3);

	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 2.1);
	float core_glow = pow(ndotv, 3.8);

	// Dense, luminous azure-cyan plasma interior
	vec3 col = mix(deep_blue.rgb * 1.05, bright_cyan.rgb * 1.18, clamp(0.28 + 0.50 * turb + 0.45 * fresnel, 0.0, 1.0));
	col += bright_cyan.rgb * core_glow * (0.75 + charge_level * 0.35);
	col += hot_white.rgb * pow(ndotv, 7.0) * (0.68 + charge_level * 0.42);
	// Crisp criss-crossing white-cyan wind threads
	col += mix(bright_cyan.rgb, hot_white.rgb, 0.85) * filaments * (1.45 + charge_level * 0.55);

	// Pure cyan rim until high charge (> 0.75), where ionized magenta begins to crackle
	float full_charge_mix = smoothstep(0.75, 1.0, charge_level);
	vec3 rim_col = mix(bright_cyan.rgb * 1.55, charge_magenta.rgb * 1.85, full_charge_mix * 0.65);
	col += rim_col * pow(1.0 - ndotv, 3.2);

	float alpha = clamp(0.80 + fresnel * 0.18 + filaments * 0.15, 0.0, 0.98) * fade_alpha;
	ALBEDO = col;
	ALPHA = alpha;
}
