// A carved rune circle on the ground: broken concentric grooves like a small
// labyrinth, with a faint teal glow pulsing in them. Drawn on a flat quad.
shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 groove_color : source_color = vec4(0.02, 0.05, 0.05, 1.0);
uniform vec4 glow_color : source_color = vec4(0.25, 0.95, 0.85, 1.0);
uniform float glow_energy = 1.2;
uniform int ring_count = 5;

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float r = length(q);
	float a = atan(q.y, q.x);
	float lines = 0.0;
	for (int i = 1; i <= ring_count; i++) {
		float rr = float(i) / (float(ring_count) + 0.5);
		float line = 1.0 - smoothstep(0.012, 0.026, abs(r - rr));
		// Each ring has one opening, at its own angle.
		float gap_at = hash(float(i)) * 6.2832;
		float off = abs(mod(a - gap_at + 3.1416, 6.2832) - 3.1416);
		lines = max(lines, line * smoothstep(0.22, 0.3, off));
		// Short spokes joining this ring to the next one in.
		float spoke_at = gap_at + 3.1416;
		float spoke = abs(mod(a - spoke_at + 3.1416, 6.2832) - 3.1416) * r;
		float between = step(rr - 1.0 / (float(ring_count) + 0.5), r) * step(r, rr);
		lines = max(lines, (1.0 - smoothstep(0.012, 0.026, spoke)) * between * step(1.5, float(i)));
	}
	lines *= 1.0 - smoothstep(0.92, 1.0, r);
	float pulse = 0.55 + 0.45 * sin(TIME * 1.3 - r * 4.0);
	ALBEDO = mix(groove_color.rgb, glow_color.rgb * glow_energy, pulse * 0.6);
	ALPHA = lines * 0.85;
}
