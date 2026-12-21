shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, blend_mix;

// High-quality reusable Storm Lightning Spirit Dragon shader:
// Thick, dense deep-cobalt & electric-indigo storm energy crackling with high-voltage
// white-blue lightning veins (reads as fierce storm lightning, never pale water).

uniform vec4 deep_color : source_color = vec4(0.015, 0.07, 0.38, 1.0);
uniform vec4 primary_color : source_color = vec4(0.08, 0.36, 0.98, 1.0);
uniform vec4 violet_charge : source_color = vec4(0.32, 0.22, 1.0, 1.0);
uniform vec4 core_color : source_color = vec4(0.84, 0.94, 1.0, 1.0);
uniform float energy : hint_range(0.5, 4.0) = 1.45;
uniform float swim_amp : hint_range(0.0, 0.25) = 0.05;
uniform float swim_speed : hint_range(0.0, 16.0) = 9.0;
uniform float fade_alpha : hint_range(0.0, 1.0) = 1.0;

varying float v_along;
varying float v_around;

void vertex() {
	v_along = UV.x;
	v_around = UV.y;
	float wave = sin(UV.x * 11.0 - TIME * swim_speed) * swim_amp * smoothstep(0.05, 0.45, UV.x);
	float lift = cos(UV.x * 8.0 - TIME * (swim_speed * 0.85)) * (swim_amp * 0.55) * smoothstep(0.08, 0.50, UV.x);
	VERTEX += NORMAL * (wave * 0.35) + vec3(0.0, lift, 0.0);
}

float hash2(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash2(i);
	float b = hash2(i + vec2(1.0, 0.0));
	float c = hash2(i + vec2(0.0, 1.0));
	float d = hash2(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	float t = TIME * 5.2;
	vec2 suv = vec2(v_along * 15.0 - t * 0.95, v_around * 6.0);
	float scales = sin(suv.x * 3.14159) * sin((suv.y + floor(suv.x) * 0.5) * 3.14159);
	float scale_mask = smoothstep(-0.1, 0.65, scales);
	float plasma = noise2(vec2(v_along * 9.0 - t * 1.5, v_around * 4.5 + sin(t * 0.6)));

	// Dense crackling high-voltage lightning veins surging down the dragon
	float step_t = floor(TIME * 20.0) * 1.13;
	float bolt_a = abs(noise2(vec2(v_along * 16.0 - step_t * 0.85, v_around * 5.5)) - 0.5);
	float bolt_b = abs(noise2(vec2(v_along * 24.0 + step_t * 0.65, v_around * 7.5)) - 0.5);
	float bolt = smoothstep(0.062, 0.010, bolt_a) + smoothstep(0.052, 0.008, bolt_b) * 0.85;

	float ndotv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 1.9);
	float head_boost = smoothstep(0.28, 0.0, v_along);

	// Thick dark storm-cobalt core -> rich electric blue/indigo -> sharp white-blue lightning rim
	vec3 mid_col = mix(primary_color.rgb, violet_charge.rgb, 0.25 + 0.35 * sin(v_along * 8.0 - t));
	vec3 col = mix(deep_color.rgb, mid_col, clamp(0.32 + 0.45 * plasma + 0.30 * scale_mask, 0.0, 1.0));
	col = mix(col, core_color.rgb * 1.25, clamp(fresnel * 0.72 + head_boost * 0.18, 0.0, 1.0));
	col += core_color.rgb * bolt * 2.1 + vec3(1.0) * pow(bolt, 2.0) * 1.5;
	col *= energy;

	float tail_fade = smoothstep(1.0, 0.72, v_along + (plasma - 0.5) * 0.20);
	float alpha = clamp((0.88 + fresnel * 0.12) * tail_fade, 0.0, 0.99) * fade_alpha;
	if (alpha < 0.02) {
		discard;
	}
	ALBEDO = col;
	ALPHA = alpha;
}
