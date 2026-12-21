shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_opaque;

// 3D Black Hole Accretion Disk & Gravitational Lensing Arch shader.
// UV.x = angle around the singularity (0..1), UV.y = radial distance from event horizon (0 = inner photon edge, 1 = outer rim).

uniform vec4 ink_color : source_color = vec4(0.03, 0.006, 0.07, 1.0);
uniform vec4 deep_color : source_color = vec4(0.26, 0.04, 0.58, 1.0);
uniform vec4 primary_color : source_color = vec4(0.62, 0.14, 1.0, 1.0);
uniform vec4 highlight_color : source_color = vec4(0.96, 0.24, 0.90, 1.0);
uniform vec4 hot_color : source_color = vec4(1.0, 0.90, 1.0, 1.0);

uniform float spin_speed : hint_range(-8.0, 8.0) = 2.6;
uniform float inward_speed : hint_range(0.0, 6.0) = 1.4;
uniform float emission_strength : hint_range(1.0, 8.0) = 3.6;
uniform float fade_alpha : hint_range(0.0, 1.0) = 1.0;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.53);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.55;
	for (int i = 0; i < 3; i++) {
		v += a * vnoise(p);
		p = p * 2.07 + vec2(11.3, 27.9);
		a *= 0.48;
	}
	return v;
}

void fragment() {
	float angle = UV.x;
	float r = clamp(UV.y, 0.0, 1.0);

	// Differential Keplerian shear: inner matter near the event horizon orbits much faster.
	float shear = angle * 6.0 - r * 3.8 - TIME * spin_speed;
	vec2 swirl_uv = vec2(shear, r * 4.5 + TIME * inward_speed);
	float plasma = fbm(swirl_uv);
	float fine_streaks = vnoise(vec2(shear * 2.4, r * 14.0 + TIME * (inward_speed * 1.4)));

	// Blazing inner photon ring right at r ~ 0.06..0.18, tapering smoothly to outer edge.
	float inner_cut = smoothstep(0.0, 0.07, r);
	float outer_fade = smoothstep(1.0, 0.35, r);
	float photon_ring = exp(-pow((r - 0.11) / 0.09, 2.0)) * (0.85 + 0.3 * fine_streaks);

	float intensity = inner_cut * outer_fade * (0.35 + 0.72 * plasma + 0.25 * fine_streaks) + photon_ring * 0.95;

	float alpha_mask = smoothstep(0.16, 0.26, intensity);
	if (alpha_mask < 0.04) {
		discard;
	}

	// Cel-stepped dark-fantasy anime plasma bands
	vec3 col = ink_color.rgb;
	col = mix(col, deep_color.rgb, smoothstep(0.22, 0.28, intensity));
	col = mix(col, primary_color.rgb, smoothstep(0.42, 0.49, intensity));
	col = mix(col, highlight_color.rgb, smoothstep(0.66, 0.73, intensity));
	col = mix(col, hot_color.rgb, smoothstep(0.86, 0.93, intensity));

	float em = mix(1.1, emission_strength, smoothstep(0.35, 0.95, intensity));
	ALBEDO = col * em;
	ALPHA = alpha_mask * fade_alpha;
}
