// A dimensional tear in space: a jagged crystalline window into a deep starry
// cosmic nebula, bordered by razor-sharp electric violet & cyan-teal fracture
// lips with a hot white hairline core and animated rim lightning crackle.
// UV.x runs along the crack (0..1), UV.y across it (0.5 = center of the tear).
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 slit_color : source_color = vec4(0.02, 0.012, 0.055, 1.0);
uniform vec4 lip_color : source_color = vec4(0.95, 0.98, 1.0, 1.0);
uniform vec4 glow_color : source_color = vec4(0.718, 0.333, 0.973, 1.0);
uniform vec4 cyan_accent : source_color = vec4(0.173, 0.988, 0.976, 1.0);
uniform vec4 violet_accent : source_color = vec4(0.718, 0.333, 0.973, 1.0);
uniform float energy = 3.0;
// Width of the open cosmic slit and of the glowing fracture lips (fractions of half-width).
uniform float slit = 0.44;
uniform float lip = 0.16;
uniform float reveal = 1.0;
uniform float fade = 1.0;
// Extra brightness for opening / shatter flash.
uniform float flash = 0.0;
// Ribbon length-to-width ratio so procedural stars stay circular instead of stretched.
uniform float aspect = 4.2;
// Starry cosmic nebula texture revealed inside the dimensional tear.
uniform sampler2D nebula_tex : source_color, hint_default_black, repeat_enable, filter_linear_mipmap;
uniform float use_nebula = 0.0;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

float noise1d(float x) {
	float i = floor(x);
	float f = fract(x);
	float u = f * f * (3.0 - 2.0 * f);
	return mix(hash11(i), hash11(i + 1.0), u);
}

float fbm1d(float x) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += a * noise1d(x);
		x = x * 2.17 + 13.7;
		a *= 0.5;
	}
	return v;
}

// High-frequency hashed-cell cosmic starfield layer with twinkle and optional cross glint.
vec3 star_layer(vec2 uv, float scale, float density, float t, float seed, bool hero) {
	vec2 gv = uv * scale;
	vec2 id = floor(gv);
	vec2 f = fract(gv) - 0.5;

	float rnd = hash21(id + seed);
	if (rnd > density) {
		return vec3(0.0);
	}

	vec2 jitter = (hash22(id + seed * 1.73 + 19.1) - 0.5) * 0.64;
	vec2 dvec = f - jitter;
	float dist = length(dvec);

	float size_var = mix(0.06, hero ? 0.22 : 0.14, hash21(id + seed * 2.9 + 7.3));
	float core = smoothstep(size_var, 0.0, dist);
	core = core * core;

	float glint = 0.0;
	if (hero) {
		// Subtle 4-point diamond star sparkle on bright hero stars.
		float ax = exp(-abs(dvec.x) * 28.0) * exp(-abs(dvec.y) * 5.5);
		float ay = exp(-abs(dvec.y) * 28.0) * exp(-abs(dvec.x) * 5.5);
		glint = (ax + ay) * 0.75 * smoothstep(0.45, 0.0, dist);
	}

	float phase = hash21(id + seed * 4.1 + 31.7) * 6.28318;
	float speed = 2.2 + hash21(id + seed * 5.3 + 11.3) * 5.5;
	float twinkle = 0.58 + 0.42 * sin(t * speed + phase);

	// Crisp white (~50%), electric cyan (~30%), pale gold (~20%).
	float col_pick = hash21(id + seed * 3.3 + 53.1);
	vec3 star_col = vec3(1.0, 0.99, 1.0);
	if (col_pick > 0.78) {
		star_col = vec3(1.0, 0.90, 0.62);
	} else if (col_pick > 0.48) {
		star_col = vec3(0.173, 0.988, 0.976);
	}

	float intensity = (hero ? 4.2 : 2.6) * twinkle;
	return star_col * (core + glint) * intensity;
}

void fragment() {
	if (UV.x > reveal) {
		discard;
	}

	float side_sign = UV.y >= 0.5 ? 1.0 : -1.0;
	float c_raw = abs(UV.y - 0.5) * 2.0;

	// Long razor-tapered needle tips with a wide open center.
	float tip_l = smoothstep(0.0, 0.24, UV.x);
	float tip_r = 1.0 - smoothstep(0.76, 1.0, UV.x);
	float ends = pow(max(tip_l * tip_r, 0.0), 0.72);

	// Jagged crystalline fracture profile along the top & bottom lips.
	float jag_seed = side_sign > 0.0 ? 0.0 : 37.4;
	float jag_macro = (fbm1d(UV.x * 16.0 + jag_seed) - 0.5) * 0.24;
	float jag_micro = (noise1d(UV.x * 52.0 + jag_seed * 1.7 + floor(TIME * 14.0) * 0.13) - 0.5) * 0.07;
	float jag = (jag_macro + jag_micro) * ends;

	float c = max(c_raw + jag, 0.0);
	float s = slit * ends;
	float l = (slit + lip) * ends;
	float aa = max(fwidth(c_raw) * 1.15, 0.004);

	float slit_mask = 1.0 - smoothstep(s - aa, s + aa, c);
	float lip_outer = 1.0 - smoothstep(l - aa, l + aa, c);
	float lip_mask = lip_outer * (1.0 - slit_mask);

	// Razor-thin hot white core hairline right along the fracture edge.
	float hairline_w = max(lip * 0.26 * ends, aa * 1.8);
	float hairline_mask = (1.0 - smoothstep(0.0, hairline_w, abs(c - s))) * ends;

	// Animated lightning crackle skimming the rim of the tear.
	float bolt_wave = fbm1d(UV.x * 26.0 - TIME * 9.0 + jag_seed * 0.5) - 0.5;
	float bolt_offset = s + lip * (0.45 + 1.15 * abs(bolt_wave)) * ends;
	float bolt_dist = abs(c_raw - bolt_offset);
	float bolt_flicker = smoothstep(0.32, 0.78, noise1d(UV.x * 14.0 + TIME * 22.0 + jag_seed));
	float rim_crackle = (1.0 - smoothstep(0.0, max(0.032 * ends, aa * 1.5), bolt_dist))
		* bolt_flicker * ends * (1.0 - slit_mask * 0.85);

	float glow = pow(max(1.0 - clamp(c, 0.0, 1.0), 0.0), 2.6) * ends * (1.0 - slit_mask);
	float shimmer = 0.86 + 0.14 * sin(TIME * 38.0 + UV.x * 34.0);

	// Deep-space starry nebula window inside the open slit.
	vec3 void_rgb = slit_color.rgb;
	if (use_nebula > 0.5) {
		vec2 p_uv = vec2(UV.x * aspect, UV.y);
		vec2 neb_uv1 = vec2(UV.x * 1.45, UV.y * 0.95) + VIEW.xy * 0.14 + vec2(TIME * 0.025, -TIME * 0.015);
		vec2 neb_uv2 = vec2(UV.x * 0.90, UV.y * 0.75) + VIEW.xy * 0.24 + vec2(-TIME * 0.018, TIME * 0.020);
		vec2 neb_uv3 = vec2(UV.x * 2.10, UV.y * 1.35) + VIEW.xy * 0.09 + vec2(TIME * 0.012, TIME * 0.016);

		vec3 neb_raw = texture(nebula_tex, neb_uv1).rgb * 0.72
			+ texture(nebula_tex, neb_uv2).rgb * 0.48;
		// Lifted high-contrast nebula clouds (never crushed to black!).
		vec3 neb = pow(max(neb_raw, vec3(0.0001)), vec3(0.72)) * 2.6;

		// Swirling violet-magenta and cyan-teal cosmic gas wisps.
		float wisp_n = texture(nebula_tex, neb_uv3).r;
		float teal_wisp = smoothstep(0.28, 0.72, texture(nebula_tex, neb_uv2 * 1.3 + vec2(0.37, 0.19)).b);
		vec3 gas_tint = mix(violet_accent.rgb, cyan_accent.rgb, teal_wisp * 0.65);
		vec3 neb_lit = neb * mix(vec3(1.0), gas_tint * 1.25, 0.38)
			+ gas_tint * smoothstep(0.18, 0.65, wisp_n) * 0.42;

		// Multi-scale twinkling cosmic starfield with parallax depth.
		vec2 star_uv_far = p_uv + VIEW.xy * 0.14 + vec2(TIME * 0.010, -TIME * 0.006);
		vec2 star_uv_mid = p_uv + VIEW.xy * 0.24 + vec2(-TIME * 0.008, TIME * 0.009);
		vec2 star_uv_near = p_uv + VIEW.xy * 0.34 + vec2(TIME * 0.006, TIME * 0.005);

		vec3 stars = vec3(0.0);
		stars += star_layer(star_uv_far, 26.0, 0.36, TIME, 1.3, false);
		stars += star_layer(star_uv_mid, 14.0, 0.28, TIME, 7.9, false);
		stars += star_layer(star_uv_near, 7.5, 0.22, TIME, 19.4, true);

		// Crisp inner depth gradient: darkest near the very rim so white-hot lips pop.
		float inner_depth = 1.0 - smoothstep(0.0, max(s, 0.001), c);
		float center_boost = 0.68 + 0.52 * inner_depth;
		vec3 deep_space = vec3(0.025, 0.012, 0.075);
		void_rgb = deep_space + neb_lit * center_boost * (1.0 + flash * 0.35) + stars * (0.75 + 0.35 * inner_depth);
	}

	// Dual-tone electric violet (#B755F8) + bright cyan-teal (#2CFCF9) fracture lips.
	float color_wave = 0.5 + 0.5 * sin(UV.x * 11.0 - TIME * 4.5 + side_sign * 1.4);
	vec3 dual_lip = mix(violet_accent.rgb, cyan_accent.rgb, color_wave * 0.55);
	vec3 lip_rgb = mix(dual_lip, lip_color.rgb, 0.38);
	vec3 hairline_rgb = mix(lip_color.rgb, vec3(1.0), 0.72);
	vec3 crackle_rgb = mix(cyan_accent.rgb, vec3(1.0), 0.55);
	vec3 outer_glow_rgb = mix(glow_color.rgb, dual_lip, 0.45);

	vec3 col = void_rgb * slit_mask
		+ lip_rgb * energy * (1.05 + flash * 0.8) * lip_mask * shimmer
		+ hairline_rgb * energy * (1.45 + flash) * hairline_mask * shimmer
		+ crackle_rgb * energy * (1.35 + flash) * rim_crackle
		+ outer_glow_rgb * energy * (0.65 + flash * 0.7) * glow;

	float alpha = max(
		max(slit_mask * slit_color.a, max(lip_mask, hairline_mask)),
		max(rim_crackle, glow * 0.85)
	);
	ALBEDO = col / max(alpha, 0.001);
	ALPHA = clamp(alpha * fade, 0.0, 1.0);
}

