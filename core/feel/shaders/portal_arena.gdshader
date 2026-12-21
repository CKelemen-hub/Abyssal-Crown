shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, blend_mix;

// Portal Boss Arena centerpiece floor: swirling deep-violet, electric-indigo & bright
// cyan-white cosmic portal vortex with sharp radiant spiral arms & rune rim.

uniform vec4 outer_violet : source_color = vec4(0.14, 0.09, 0.48, 1.0);
uniform vec4 mid_purple : source_color = vec4(0.46, 0.22, 0.98, 1.0);
uniform vec4 inner_cyan : source_color = vec4(0.14, 0.86, 1.0, 1.0);
uniform vec4 hot_core : source_color = vec4(0.90, 0.99, 1.0, 1.0);

float hash2(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x),
		mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	float ang = atan(p.y, p.x);
	float t = TIME * 1.05;

	// High-contrast spiral vortex ribbons + radiant cyan energy filaments
	float warp = noise2(p * 3.8 + vec2(t * 0.35, -t * 0.25)) * 2.4;
	float arm_a = 0.5 + 0.5 * sin(ang * 6.0 - r * 14.0 + t * 2.0 + warp);
	float arm_b = 0.5 + 0.5 * sin(ang * 11.0 - r * 20.0 - t * 1.4 - warp * 0.7);
	float rays = pow(0.5 + 0.5 * sin(ang * 16.0 + r * 6.0 + t * 1.2 + warp * 0.6), 3.0);
	float ribbons = pow(arm_a, 1.8) * 0.72 + pow(arm_b, 2.4) * 0.45;

	// Deep indigo abyss base -> vibrant violet spiral arms -> glowing electric cyan inner vortex
	vec3 col = mix(outer_violet.rgb * 0.85, mid_purple.rgb * 1.25, smoothstep(0.98, 0.36, r) * (0.28 + 0.85 * ribbons));
	col = mix(col, inner_cyan.rgb * 1.45, smoothstep(0.66, 0.14, r) * (0.35 + 0.75 * ribbons));
	col += inner_cyan.rgb * rays * smoothstep(0.88, 0.18, r) * 0.55;
	col += hot_core.rgb * smoothstep(0.22, 0.0, r) * 1.85;

	// Crisp glowing violet-cyan energy ring near outer stone lip
	float rim_ring = smoothstep(0.86, 0.94, r) * smoothstep(1.0, 0.96, r);
	col += mix(mid_purple.rgb, inner_cyan.rgb, 0.6) * rim_ring * 1.65;

	ALBEDO = col;
	ALPHA = 1.0;
}
