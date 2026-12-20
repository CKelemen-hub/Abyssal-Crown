shader_type spatial;
render_mode blend_mix, cull_disabled, unshaded, depth_draw_opaque;
// Stylized anime lightning ribbon shader:
// Crisp 3-band cel-shaded bolt with dark navy/indigo ink outline, rich saturated
// electric cobalt/indigo body, and razor-thin white-lavender core filament.
// Uses alpha blending (not additive) so bolts stay dark, punchy, and readable
// without washing out into white bloom blobs.

uniform vec4 ink_color : source_color = vec4(0.04, 0.05, 0.16, 1.0);
uniform vec4 bolt_color : source_color = vec4(0.18, 0.34, 0.96, 1.0);
uniform vec4 core_color : source_color = vec4(0.92, 0.96, 1.0, 1.0);
uniform float core_energy : hint_range(0.5, 6.0) = 2.6;
uniform float body_energy : hint_range(0.5, 4.0) = 1.65;
uniform float reveal : hint_range(0.0, 1.0) = 1.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float seed = 0.0;

float hash1(float n) {
	return fract(sin(n) * 43758.5453123);
}

float noise1(float x) {
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(hash1(i), hash1(i + 1.0), f);
}

void fragment() {
	// UV.x = 0 at root -> 1 at tip; UV.y = 0..1 across ribbon width.
	float along = UV.x;
	if (along > reveal) {
		discard;
	}

	// Crisp animated anime crackle wobble along the bolt edge.
	float n = noise1(along * 18.0 - TIME * 16.0 + seed * 13.7) * 2.0 - 1.0;
	float dist = abs(UV.y - 0.5) * 2.0 + n * 0.14;

	// Taper razor-thin toward the tip and slightly at the very root.
	float tip_taper = mix(1.0, 0.32, pow(along, 1.25));
	float root_taper = smoothstep(0.0, 0.06, along);
	float half_w = tip_taper * root_taper;

	float d = dist / max(half_w, 0.001);

	// 3 crisp stepped cel-shaded bands (dark ink rim -> rich cobalt/indigo glow -> razor-thin white core).
	float outer_mask = 1.0 - smoothstep(0.84, 1.0, d);
	float body_mask = 1.0 - smoothstep(0.56, 0.74, d);
	float core_mask = 1.0 - smoothstep(0.11, 0.20, d);

	// Subtle electric pulse flicker near the tip.
	float pulse = 0.88 + 0.12 * sin(TIME * 38.0 + along * 12.0 + seed);

	vec3 col = ink_color.rgb;
	col = mix(col, bolt_color.rgb * body_energy, body_mask);
	col = mix(col, core_color.rgb * core_energy * pulse, core_mask);

	// Fade smoothly near the advancing head & over lifetime.
	float head_soft = smoothstep(reveal, max(reveal - 0.08, 0.0), along);
	float alpha = outer_mask * fade * mix(0.85, 1.0, head_soft);
	if (alpha < 0.04) {
		discard;
	}

	ALBEDO = col;
	ALPHA = alpha;
}
