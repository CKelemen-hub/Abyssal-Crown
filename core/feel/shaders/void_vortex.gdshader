shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_opaque;

// Cel-painted anime dark-fantasy Void Vortex ribbon shader.
// Faithful real-time Godot 4 port of Blender's MAT_Void_Ribbon / MAT_Void_Energy / MAT_Void_ShadowRibbon.
// UV.x = u along ribbon length (0..1), UV.y = v across width (0..1)
// COLOR.r = taper envelope, COLOR.g = per-ribbon random seed (0..1)

uniform vec4 ink_color : source_color = vec4(0.04, 0.01, 0.09, 1.0);
uniform vec4 deep_color : source_color = vec4(0.24, 0.05, 0.56, 1.0);
uniform vec4 primary_color : source_color = vec4(0.56, 0.14, 1.0, 1.0);
uniform vec4 highlight_color : source_color = vec4(0.94, 0.22, 0.92, 1.0);
uniform vec4 hot_color : source_color = vec4(1.0, 0.84, 1.0, 1.0);

uniform float emission_strength : hint_range(0.5, 6.0) = 2.6;
uniform float scroll_speed : hint_range(-6.0, 6.0) = 1.85;
uniform float flutter_amp : hint_range(0.0, 0.35) = 0.09;
uniform float flutter_freq : hint_range(0.5, 12.0) = 4.2;
uniform float shadow_mode : hint_range(0.0, 1.0) = 0.0;
uniform float fade_alpha : hint_range(0.0, 1.0) = 1.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.55;
	for (int i = 0; i < 3; i++) {
		v += a * vnoise(p);
		p = p * 2.13 + vec2(17.1, 31.7);
		a *= 0.48;
	}
	return v;
}

void vertex() {
	float seed = COLOR.g * 6.2831853;
	float u = UV.x;
	float env = sin(clamp(u, 0.0, 1.0) * 3.14159265);
	float wave = sin(TIME * flutter_freq + u * 10.0 + seed) * flutter_amp * env;
	float wave2 = cos(TIME * (flutter_freq * 0.65) - u * 6.0 + seed * 1.7) * (flutter_amp * 0.55) * env;
	VERTEX += NORMAL * wave + vec3(0.0, wave2, 0.0);
}

void fragment() {
	float u = UV.x;
	float v = UV.y;
	float env = clamp(COLOR.r, 0.0, 1.0);
	float seed = COLOR.g * 13.7;

	// Core profile across width (1 in center, 0 at edges)
	float across = 1.0 - abs(v * 2.0 - 1.0);
	across = pow(clamp(across, 0.0, 1.0), 0.72);

	// Tapered ends along ribbon length
	float end_fade = smoothstep(0.0, 0.14, u) * smoothstep(1.0, 0.84, u);
	float base_field = across * max(env, 0.15) * end_fade;

	// Scrolling brush-streak noise + static bristle texture
	vec2 streak_uv = vec2(u * 5.5 - TIME * scroll_speed + seed, v * 2.4 + seed * 0.3);
	float streaks = fbm(streak_uv);
	float bristles = vnoise(vec2(u * 18.0 + seed, v * 5.0));

	// Periodic moving hot spots along the ribbon
	float hotspot = pow(0.5 + 0.5 * sin(u * 12.566 - TIME * (scroll_speed * 2.1) + seed), 4.0) * across;

	float field = base_field * (0.58 + 0.55 * streaks + 0.22 * bristles) + hotspot * 0.32 * end_fade;

	// Hard-cut alpha silhouette with crisp painterly ink fringe
	float alpha_mask = smoothstep(0.14, 0.20, field);
	if (alpha_mask < 0.05) {
		discard;
	}

	vec3 col;
	float em = 1.0;

	if (shadow_mode > 0.5) {
		// Dark shadow ribbon: near-black core with sharp electric-violet cel rim
		float rim = smoothstep(0.18, 0.26, field) * (1.0 - smoothstep(0.36, 0.46, field));
		col = mix(ink_color.rgb, primary_color.rgb * 1.5, rim);
		em = mix(0.85, 1.75, rim);
		ALPHA = alpha_mask * 0.92 * fade_alpha;
	} else {
		// Hard cel-shaded anime bands: ink fringe -> deep violet -> violet -> magenta -> pink-white hot core
		col = ink_color.rgb;
		col = mix(col, deep_color.rgb, smoothstep(0.20, 0.25, field));
		col = mix(col, primary_color.rgb, smoothstep(0.35, 0.41, field));
		col = mix(col, highlight_color.rgb, smoothstep(0.56, 0.62, field));
		col = mix(col, hot_color.rgb, smoothstep(0.78, 0.84, field));

		float glow_band = smoothstep(0.34, 0.85, field);
		em = mix(1.0, emission_strength, glow_band);
		ALPHA = alpha_mask * fade_alpha;
	}

	ALBEDO = col * em;
}
