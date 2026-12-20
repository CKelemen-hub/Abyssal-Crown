// Ink ribbon: a dark, see-through body with one crisp glowing edge, revealed
// head-first and burned away through noise (the frontier glows as it goes).
// Used by slashes, shock rings and blade swirls.
// UV.x runs along the ribbon (0 = tail, 1 = head); UV.y across it
// (0 = inner edge, 1 = outer, glowing edge).
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 ink_color : source_color = vec4(0.02, 0.03, 0.045, 0.92);
uniform vec4 edge_color : source_color = vec4(0.31, 0.86, 0.78, 1.0);
uniform float edge_energy = 3.0;
// Optional tint blended into the middle of the body (alpha = how much).
uniform vec4 core_color : source_color = vec4(0.0, 0.0, 0.0, 0.0);
uniform float core_energy = 1.0;
// Width of the glowing edge, as a fraction of the ribbon's width.
uniform float edge_width = 0.16;
// 0 = constant width, 1 = crescent (thin at both tips).
uniform float taper = 1.0;
// How far along the ribbon the head has travelled (0..1).
uniform float reveal = 1.0;
// 0 = whole, 1 = burned away.
uniform float dissolve = 0.0;
uniform float noise_scale = 5.0;
uniform float seed = 0.0;
// Wraps the noise around for closed rings (UV.x 0 and 1 meet).
uniform float repeat_x = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.13 + 3.1) * 0.3 + noise(p * 4.37 + 7.7) * 0.15;
}

void fragment() {
	float x = UV.x;
	if (x > reveal) {
		discard;
	}
	// The head moves, so measure the crescent within the part shown so far.
	float xs = clamp(x / max(reveal, 0.001), 0.0, 1.0);
	float thick = mix(1.0, pow(max(sin(3.14159 * xs), 0.0), 0.65), taper);
	float inner = 1.0 - thick;
	if (UV.y < inner) {
		discard;
	}
	float across = (UV.y - inner) / max(thick, 0.001);

	float n = fbm(vec2(x * noise_scale * 2.0 * repeat_x, across * noise_scale * 0.6) + seed * 17.0);
	// Painterly brush striations stretched along the swing direction.
	float brush = noise(vec2(x * noise_scale * 1.1 * repeat_x, across * noise_scale * 3.4) + seed * 9.3);
	// The tail and the inner side burn first.
	float threshold = dissolve * 1.5 - 0.3 + (1.0 - xs) * 0.2 + (1.0 - across) * 0.15;
	float d = n - threshold;
	if (d < 0.0) {
		discard;
	}
	float burn = (1.0 - smoothstep(0.0, 0.075, d)) * step(0.001, dissolve);
	float aa = fwidth(across) * 1.5;
	float edge = smoothstep(1.0 - edge_width - aa, 1.0 - edge_width + aa, across);
	// Secondary inner brush vein that catches the core tint.
	float vein = smoothstep(0.56, 0.84, brush) * smoothstep(0.2, 0.72, across) * (1.0 - edge);
	// A hairline of white-hot at the very rim sells "crisp".
	float rim = smoothstep(0.95 - aa, 0.985, across);

	vec3 body = mix(ink_color.rgb, core_color.rgb * (core_energy + 0.55 * vein), clamp(core_color.a * (smoothstep(0.15, 0.75, across) + vein * 0.65), 0.0, 1.0) * (1.0 - edge));
	vec3 glow = edge_color.rgb * edge_energy;
	vec3 col = mix(body, glow, max(edge, burn));
	col = mix(col, vec3(edge_energy * 0.95), rim * 0.42);
	float alpha = mix(ink_color.a * smoothstep(0.0, 0.38, across) * mix(0.82, 1.0, brush), 1.0, max(edge, burn));
	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
