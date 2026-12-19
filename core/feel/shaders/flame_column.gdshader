// Dark flame column: black flame body rising up a tube, breaking into tongues
// toward the top, with glowing edges where the flame thins and along its
// silhouette. UV.x goes around the tube, UV.y up (0 = base, 1 = top).
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 ink_color : source_color = vec4(0.02, 0.03, 0.045, 0.9);
uniform vec4 edge_color : source_color = vec4(0.31, 0.86, 0.78, 1.0);
uniform float edge_energy = 3.0;
// Optional tint in the flame body (alpha = how much).
uniform vec4 core_color : source_color = vec4(0.0, 0.0, 0.0, 0.0);
uniform float rise_speed = 1.6;
uniform float noise_scale = 3.0;
// 0 = full column, 1 = burned away.
uniform float dissolve = 0.0;
uniform float seed = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	// Wraps around the tube without a seam: sample on a circle.
	float ang = UV.x * 6.28318;
	vec2 base = vec2(cos(ang), sin(ang)) * noise_scale * 0.5;
	float y = UV.y;
	float t = TIME * rise_speed;
	float n = noise(base + vec2(seed, y * noise_scale * 1.4 - t)) * 0.6
		+ noise(base * 2.1 + vec2(seed * 3.0, y * noise_scale * 2.8 - t * 1.7)) * 0.4;
	// Flames thin out with height and as the column dissolves.
	float threshold = smoothstep(0.15, 1.0, y) * 0.75 + dissolve * 0.9 - 0.1;
	float d = n - threshold;
	if (d < 0.0) {
		discard;
	}
	float facing = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float sil = pow(1.0 - facing, 2.5);
	float edge = 1.0 - smoothstep(0.0, 0.1, d);
	vec3 body = mix(ink_color.rgb, core_color.rgb, core_color.a * (1.0 - facing));
	vec3 col = mix(body, edge_color.rgb * edge_energy, max(edge, sil * 0.8));
	float alpha = mix(ink_color.a, 1.0, edge) * (1.0 - smoothstep(0.85, 1.0, y)) * smoothstep(0.0, 0.05, y);
	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
