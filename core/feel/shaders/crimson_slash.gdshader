shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_opaque;

// Cel-painted dark-fantasy anime Crimson Dimensional Slash ribbon shader.
// Directional sweeping reveal along UV.x (0..1) with ink-black shadow trail mode,
// saturated crimson energy bands, and white/pink-hot leading streaks.
// UV.x = u along slash arc (0 = tail, 1 = tip), UV.y = v across blade width (0..1)
// COLOR.r = width taper envelope, COLOR.g = per-ribbon seed

uniform vec4 ink_color : source_color = vec4(0.035, 0.005, 0.015, 1.0);
uniform vec4 deep_color : source_color = vec4(0.38, 0.015, 0.06, 1.0);
uniform vec4 crimson_color : source_color = vec4(0.92, 0.06, 0.16, 1.0);
uniform vec4 pink_color : source_color = vec4(1.0, 0.34, 0.46, 1.0);
uniform vec4 hot_color : source_color = vec4(1.0, 0.92, 0.94, 1.0);

uniform float sweep_head : hint_range(-0.2, 1.4) = 1.0;
uniform float sweep_tail : hint_range(-0.2, 1.4) = 0.0;
uniform float emission_strength : hint_range(1.0, 8.0) = 3.6;
uniform float scroll_speed : hint_range(-10.0, 10.0) = 5.5;
uniform float shadow_mode : hint_range(0.0, 1.0) = 0.0;
uniform float hot_streak_mode : hint_range(0.0, 1.0) = 0.0;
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
		p = p * 2.1 + vec2(13.7, 29.3);
		a *= 0.48;
	}
	return v;
}

void fragment() {
	float u = UV.x;
	float v = UV.y;
	float env = clamp(COLOR.r, 0.0, 1.0);
	float seed = COLOR.g * 19.3;

	// Directional sweep window: blade cuts from sweep_tail -> sweep_head
	float head_mask = 1.0 - smoothstep(sweep_head - 0.14, sweep_head + 0.02, u);
	float tail_mask = smoothstep(sweep_tail - 0.04, sweep_tail + 0.22, u);
	float sweep = head_mask * tail_mask;
	if (sweep < 0.02) {
		discard;
	}

	// Blade cross-section: razor-sharp leading edge (near v = 0.72), ragged ink trail behind (v -> 0.0)
	float edge_profile = 1.0 - abs(v - 0.65) * 1.85;
	edge_profile = pow(clamp(edge_profile, 0.0, 1.0), 0.75);

	// Directional brush-streak & dimensional tear noise
	float streaks = fbm(vec2(u * 7.5 - TIME * scroll_speed + seed, v * 3.0 + seed * 0.5));
	float jagged = vnoise(vec2(u * 22.0 - TIME * (scroll_speed * 1.5) + seed, v * 6.0));
	float tip_boost = smoothstep(sweep_head - 0.28, sweep_head, u) * head_mask;

	float field = edge_profile * max(env, 0.18) * sweep * (0.62 + 0.52 * streaks + 0.24 * jagged) + tip_boost * 0.35 * edge_profile;

	float alpha_mask = smoothstep(0.14, 0.22, field);
	if (alpha_mask < 0.04) {
		discard;
	}

	vec3 col;
	float em = 1.0;

	if (shadow_mode > 0.5) {
		// Ink-black shadow energy trailing behind crimson with razor-sharp red rim
		float rim = smoothstep(0.16, 0.26, field) * (1.0 - smoothstep(0.40, 0.54, field));
		col = mix(ink_color.rgb, crimson_color.rgb * 1.9, rim);
		em = mix(0.85, 2.0, rim);
		ALPHA = alpha_mask * 0.94 * fade_alpha;
	} else if (hot_streak_mode > 0.5) {
		// White/pink-hot thin leading streak
		col = mix(pink_color.rgb, hot_color.rgb, smoothstep(0.28, 0.58, field));
		em = emission_strength * 1.35;
		ALPHA = alpha_mask * fade_alpha;
	} else {
		// Hard cel-shaded anime crimson bands: ink -> deep blood -> saturated crimson -> pink -> white-hot
		col = ink_color.rgb;
		col = mix(col, deep_color.rgb, smoothstep(0.20, 0.25, field));
		col = mix(col, crimson_color.rgb, smoothstep(0.35, 0.41, field));
		col = mix(col, pink_color.rgb, smoothstep(0.60, 0.66, field));
		col = mix(col, hot_color.rgb, smoothstep(0.80, 0.86, field));
		em = mix(1.0, emission_strength, smoothstep(0.32, 0.88, field));
		ALPHA = alpha_mask * fade_alpha;
	}

	ALBEDO = col * em;
}
