// Magic circle on the floor: concentric rings, a band of drawn runes, curved
// blade strokes swirling toward the centre and thin pale outer rings. It grows
// out from the middle as `expand` goes 0 -> 1. Drawn on a flat quad (UV 0..1).
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 main_color : source_color = vec4(0.75, 0.04, 0.09, 1.0);
uniform float main_energy = 2.4;
// The hot core of each line and the thin outer rings.
uniform vec4 hot_color : source_color = vec4(1.0, 0.7, 0.71, 1.0);
uniform float hot_energy = 2.0;
// The dark wash inside the circle.
uniform vec4 fill_color : source_color = vec4(0.18, 0.0, 0.02, 0.45);
uniform float expand = 1.0;
uniform float fade = 1.0;
uniform float spin = 0.0;
uniform float rune_count = 16.0;
// 0 = no blade strokes, 1 = full.
uniform float blades = 1.0;
uniform float blade_count = 9.0;
// Thin pale rings just outside the circle (0 = off).
uniform float outer_rings = 1.0;
// The quad reaches this far past the circle's radius (room for the outer rings).
uniform float extent = 1.25;
uniform float seed = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p + seed, vec2(127.1, 311.7))) * 43758.5453);
}

float line(float d, float w, float aa) {
	return 1.0 - smoothstep(w - aa, w + aa, abs(d));
}

// One rune: a few strokes chosen from a 3x3 grid by the hash of the cell.
float rune(vec2 q, vec2 id) {
	float m = 0.0;
	float aa = 0.06;
	for (int i = 0; i < 4; i++) {
		float h = hash(id + float(i) * 3.7);
		if (h < 0.3) {
			continue;
		}
		float k = floor(hash(id * 1.7 + float(i)) * 4.0);
		float c = (floor(hash(id * 2.3 + float(i) * 5.1) * 3.0) - 1.0) * 0.32;
		float d;
		if (k < 1.0) {
			d = q.x - c;
		} else if (k < 2.0) {
			d = q.y - c;
		} else if (k < 3.0) {
			d = (q.x - q.y) * 0.7071;
		} else {
			d = (q.x + q.y) * 0.7071;
		}
		m = max(m, line(d, 0.07, aa) * step(max(abs(q.x), abs(q.y)), 0.55));
	}
	return m;
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * extent;
	float r = length(p) / max(expand, 0.001);
	if (r > 1.25) {
		discard;
	}
	float a = atan(p.y, p.x) + spin;
	float an = a / 6.28318 + 0.5;
	float aa = fwidth(r) * 1.3;

	float rings = line(r - 0.96, 0.012, aa) + line(r - 0.9, 0.022, aa) + line(r - 0.64, 0.014, aa) + line(r - 0.58, 0.01, aa) + line(r - 0.22, 0.012, aa);
	rings = clamp(rings, 0.0, 1.0);

	// Rune band between the two middle rings.
	float band = step(0.66, r) * step(r, 0.88);
	float cell = an * rune_count;
	vec2 q = vec2((fract(cell) - 0.5) * 2.0, (r - 0.77) / 0.1);
	float runes = rune(q, vec2(floor(cell), 1.0)) * band;

	// Curved blades sweeping in toward the centre, thick in the middle.
	float swirl = an * blade_count + r * 1.4;
	float bf = fract(swirl);
	float bid = floor(swirl);
	float blen = 0.35 + hash(vec2(bid, 9.0)) * 0.45;
	float along = clamp((0.92 - r) / blen, 0.0, 1.0);
	float bw = 0.09 * sin(3.14159 * along) * step(r, 0.92);
	float blade = (1.0 - smoothstep(bw * 0.6, bw, abs(bf - 0.5))) * step(0.001, along) * blades;
	float blade_core = (1.0 - smoothstep(bw * 0.15, bw * 0.35, abs(bf - 0.5))) * step(0.001, along) * blades;

	float outer = (line(r - 1.06, 0.006, aa) + line(r - 1.16, 0.004, aa) * 0.7) * outer_rings;
	float inside = 1.0 - smoothstep(0.95, 0.97, r);

	vec3 col = fill_color.rgb;
	float alpha = fill_color.a * inside * smoothstep(0.0, 0.9, r);
	float lit = max(max(rings, runes), blade);
	col = mix(col, main_color.rgb * main_energy, lit);
	alpha = max(alpha, lit);
	float hot = max(max(rings * 0.4, runes * 0.3), blade_core * 0.8);
	col = mix(col, hot_color.rgb * hot_energy, hot * 0.35);
	col = mix(col, hot_color.rgb * hot_energy * 0.8, outer);
	alpha = max(alpha, outer * 0.8);
	// The freshly grown rim burns brightest.
	float front = line(r - 1.0, 0.05, aa) * step(expand, 0.98);
	col = mix(col, hot_color.rgb * hot_energy * 1.4, front * 0.6);
	alpha = max(alpha, front * 0.6);
	ALBEDO = col;
	ALPHA = clamp(alpha * fade, 0.0, 1.0);
}
