// Afterimage shell: a dark solid silhouette with a glowing rim that breaks
// apart through cellular (Voronoi) noise in world space; the breaking edge glows.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;

uniform vec4 body_color : source_color = vec4(0.043, 0.055, 0.082, 1.0);
uniform vec4 rim_color : source_color = vec4(0.31, 0.86, 0.78, 1.0);
uniform float rim_energy = 1.3;
uniform float rim_power = 3.2;
uniform vec4 burn_color : source_color = vec4(0.31, 0.86, 0.78, 1.0);
uniform float burn_energy = 3.0;
// 0 = whole, 1 = gone.
uniform float dissolve = 0.0;
uniform float cell_scale = 5.0;
// Pushes vertices toward `pull_center` (world) to implode the shape.
uniform float pull = 0.0;
uniform vec3 pull_center = vec3(0.0);

varying vec3 world_pos;

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

float voronoi(vec2 x) {
	vec2 n = floor(x);
	vec2 f = fract(x);
	float md = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = hash2(n + g);
			vec2 r = g + o - f;
			md = min(md, dot(r, r));
		}
	}
	return sqrt(md);
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wp = mix(wp, pull_center, pull);
	world_pos = wp;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
}

void fragment() {
	float v = voronoi(world_pos.xz * cell_scale + world_pos.y * 2.3) * 0.75 + voronoi(world_pos.xy * cell_scale * 1.7) * 0.25;
	float d = v - dissolve * 1.15 + 0.05;
	if (d < 0.0) {
		discard;
	}
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - facing, rim_power);
	vec3 col = body_color.rgb + rim_color.rgb * rim * rim_energy;
	float burn = (1.0 - smoothstep(0.0, 0.08, d)) * step(0.001, dissolve);
	col = mix(col, burn_color.rgb * burn_energy, burn);
	ALBEDO = col;
}
