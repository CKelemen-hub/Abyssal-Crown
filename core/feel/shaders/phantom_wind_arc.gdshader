shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

// Soft translucent anime wind crescent wisps & vapor shells (no heavy black outlines).

uniform vec4 base_color : source_color = vec4(0.65, 0.90, 1.0, 1.0);
uniform vec4 core_color : source_color = vec4(0.96, 0.99, 1.0, 1.0);
uniform float emission_strength : hint_range(0.5, 6.0) = 1.9;
uniform float scroll_speed : hint_range(-10.0, 10.0) = 4.2;
uniform float opacity : hint_range(0.0, 1.0) = 0.68;
uniform float fade_alpha : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	float u = UV.x;
	float v = UV.y;

	// Tapered crescent silhouette along length (U) and width (V)
	float u_fade = smoothstep(0.0, 0.18, u) * smoothstep(1.0, 0.72, u);
	float v_dist = abs(v - 0.5) * 2.0;
	float v_fade = 1.0 - smoothstep(0.25, 1.0, v_dist);

	// Subtle wispy wind-streak striations scrolling along the arc
	float streak = 0.72 + 0.28 * sin((u * 14.0 - TIME * scroll_speed) + sin(v * 9.0) * 1.5);
	float core_mask = 1.0 - smoothstep(0.0, 0.45, v_dist);

	vec3 col = mix(base_color.rgb, core_color.rgb, core_mask * 0.75) * emission_strength;
	float alpha = u_fade * v_fade * streak * opacity * fade_alpha;
	if (alpha < 0.015) {
		discard;
	}
	ALBEDO = col;
	ALPHA = alpha;
}
