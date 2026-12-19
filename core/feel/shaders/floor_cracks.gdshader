// Glowing cracks in the floor (a jagged cell network). With `flicker` above 0
// the cracks crackle like live electricity. `shape` 0 = a strip that is soft at
// its ends and sides (UV.x along), 1 = a disc around the centre. Additive.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 color : source_color = vec4(0.36, 0.9, 1.0, 1.0);
uniform vec4 hot_color : source_color = vec4(0.9, 0.97, 1.0, 1.0);
uniform float energy = 2.2;
uniform float shape = 0.0;
// Cells per UV unit along each axis (the strip is long, so x is larger).
uniform vec2 cells = vec2(14.0, 2.0);
uniform float width = 0.06;
uniform float flicker = 1.0;
uniform float fade = 1.0;
// Strip: how far the cracks have spread along UV.x. Disc: radius (0..1).
uniform float reveal = 1.0;
uniform float seed = 0.0;

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p + seed) * 43758.5453);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1)) + seed) * 45758.5453);
}

// Distance to the nearest cell border, and the id of the nearest cell.
vec3 cell_edges(vec2 x) {
	vec2 n = floor(x);
	vec2 f = fract(x);
	vec2 mg;
	vec2 mr;
	float md = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 r = g + hash2(n + g) - f;
			float d = dot(r, r);
			if (d < md) {
				md = d;
				mr = r;
				mg = g;
			}
		}
	}
	md = 8.0;
	for (int j = -2; j <= 2; j++) {
		for (int i = -2; i <= 2; i++) {
			vec2 g = mg + vec2(float(i), float(j));
			vec2 r = g + hash2(n + g) - f;
			if (dot(mr - r, mr - r) > 0.00001) {
				md = min(md, dot(0.5 * (mr + r), normalize(r - mr)));
			}
		}
	}
	return vec3(md, n + mg);
}

void fragment() {
	vec2 uv = UV;
	float mask;
	float spread;
	if (shape < 0.5) {
		mask = smoothstep(0.0, 0.06, uv.x) * (1.0 - smoothstep(0.9, 1.0, uv.x)) * (1.0 - smoothstep(0.3, 0.5, abs(uv.y - 0.5)));
		spread = 1.0 - step(reveal, uv.x);
	} else {
		float r = length(uv * 2.0 - 1.0);
		mask = 1.0 - smoothstep(0.55, 1.0, r);
		spread = 1.0 - step(reveal, r);
	}
	if (mask * spread <= 0.001) {
		discard;
	}
	vec3 e = cell_edges(uv * cells);
	float aa = fwidth(e.x) * 1.2;
	float crack = 1.0 - smoothstep(width - aa, width + aa, e.x);
	float core = 1.0 - smoothstep(width * 0.3 - aa, width * 0.3 + aa, e.x);
	// Each cell flickers on its own clock.
	float tick = floor(TIME * 18.0);
	float live = mix(1.0, step(0.35, hash(e.yz + tick)) * (0.6 + 0.4 * hash(e.yz * 3.1 + tick)), flicker);
	float strength = crack * mask * spread * live * fade;
	vec3 col = color.rgb * energy * strength + hot_color.rgb * energy * core * mask * spread * live * fade * 0.8;
	ALBEDO = col;
	ALPHA = 1.0;
}
