shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

// High-quality reusable painterly anime Storm Wind Ribbon shader (Image 1 & Image 2):
//   - Thick, silky brushed turquoise-teal & cobalt-blue wind currents with luminous icy-white ridges
//   - Smooth directional reveal & tapered feathered edges
//   - Optional crackling electric white-blue lightning veins running along the wind arc
//   - Reusable across Dash trails, Launch cyclones, LMB crescent wind-wings & future skills!

uniform vec4 deep_color : source_color = vec4(0.05, 0.34, 0.96, 1.0);
uniform vec4 primary_color : source_color = vec4(0.06, 0.86, 0.84, 1.0);
uniform vec4 core_color : source_color = vec4(0.92, 1.0, 1.0, 1.0);
uniform vec4 bolt_color : source_color = vec4(0.75, 0.94, 1.0, 1.0);

uniform float energy : hint_range(0.4, 4.0) = 1.65;
uniform float scroll_speed : hint_range(-12.0, 12.0) = 3.8;
uniform float reveal : hint_range(0.0, 1.0) = 1.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float opacity : hint_range(0.0, 1.0) = 0.92;
uniform float lightning_strength : hint_range(0.0, 2.5) = 0.35;
uniform float seed : hint_range(0.0, 50.0) = 0.0;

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

float fbm2(vec2 p) {
	float v = 0.0;
	float a = 0.55;
	for (int i = 0; i < 3; i++) {
		v += a * noise2(p);
		p = p * vec2(2.05, 2.2) + vec2(3.7, 1.9);
		a *= 0.48;
	}
	return v;
}

void fragment() {
	float u = UV.x;
	float v = UV.y;
	float t = TIME * scroll_speed;

	// Progressive directional reveal along ribbon length (u = 0 -> 1)
	float rev_mask = 1.0 - smoothstep(reveal - 0.14, reveal + 0.02, u);
	// Tapered organic crescent silhouette along length (u) & across width (v)
	float u_taper = smoothstep(0.0, 0.14, u) * smoothstep(1.0, 0.72, u);
	float v_dist = abs(v - 0.5) * 2.0;

	// Stretched silky painterly wind-brush flow noise
	float flow_a = fbm2(vec2(u * 4.5 - t * 0.65 + seed, v * 3.8 + sin(u * 6.0 - t * 0.4) * 0.35));
	float flow_b = fbm2(vec2(u * 9.0 - t * 1.15 - seed, v * 7.5));
	float silk = clamp(flow_a * 0.68 + flow_b * 0.42, 0.0, 1.0);

	// Soft feathered painterly ribbon width (erosion increases as fade drops)
	float edge_erode = mix(0.32, 0.0, fade) + (1.0 - silk) * 0.28;
	float v_mask = 1.0 - smoothstep(max(0.18, 0.84 - edge_erode), 1.0, v_dist + (flow_a - 0.5) * 0.22);

	// Silky internal wind strands (long crisp mint-white currents inside turquoise body)
	float strands = smoothstep(0.46, 0.82, sin(v * 14.0 + flow_a * 5.2 - u * 5.0) * 0.5 + 0.5) * (1.0 - v_dist * 0.65);

	// Color gradient across width: cobalt-blue outer rim -> vibrant emerald-turquoise -> silky icy-white core
	vec3 col = mix(deep_color.rgb, primary_color.rgb, smoothstep(0.12, 0.72, 1.0 - v_dist * 0.6 + (silk - 0.45) * 0.55));
	col = mix(col, core_color.rgb * 1.25, clamp(strands * 0.78 + pow(max(0.0, 1.0 - v_dist), 2.4) * 0.42, 0.0, 1.0));

	// Crackling electric lightning veins racing through the crescent/wind ribbon (Image 2)
	if (lightning_strength > 0.01) {
		float step_t = floor(TIME * 20.0) * 1.73 + seed;
		float jag_a = abs(noise2(vec2(u * 13.0 - step_t * 0.45, v * 5.5 + sin(u * 18.0 + step_t) * 0.6)) - 0.5);
		float jag_b = abs(noise2(vec2(u * 21.0 + step_t * 0.65, v * 8.0)) - 0.5);
		float bolt = (smoothstep(0.048, 0.008, jag_a) + smoothstep(0.040, 0.006, jag_b) * 0.8) * (1.0 - v_dist * 0.45);
		col += bolt_color.rgb * bolt * (2.2 * lightning_strength) + vec3(1.0) * pow(bolt, 2.0) * (1.6 * lightning_strength);
	}

	col *= energy;

	float alpha = u_taper * v_mask * rev_mask * opacity * fade * clamp(0.65 + silk * 0.55, 0.0, 1.0);
	if (alpha < 0.02) {
		discard;
	}
	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 0.96);
}
