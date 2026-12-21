shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

// Universal Shadow Soldier silhouette shader (world-space triplanar — works on ANY mob GLB
// regardless of UV layout). Pitch-black obsidian body laced with crackling purple-white
// lightning veins and rising cel-shaded violet/lavender anime flames along the rim & crest.

uniform vec4 ink_color : source_color = vec4(0.025, 0.01, 0.05, 1.0);
uniform vec4 deep_purple : source_color = vec4(0.24, 0.05, 0.56, 1.0);
uniform vec4 flame_purple : source_color = vec4(0.62, 0.18, 1.0, 1.0);
uniform vec4 lavender_glow : source_color = vec4(0.88, 0.68, 1.0, 1.0);
uniform vec4 lightning_hot : source_color = vec4(1.0, 0.94, 1.0, 1.0);
uniform float emission_strength : hint_range(1.0, 6.0) = 2.9;
uniform float flame_speed : hint_range(0.5, 6.0) = 2.6;
uniform float lightning_speed : hint_range(1.0, 12.0) = 5.5;

varying vec3 v_world_pos;
varying vec3 v_world_norm;
varying vec3 v_local_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.53);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.55;
	for (int i = 0; i < 3; i++) {
		v += a * vnoise(p);
		p = p * 2.12 + vec2(13.1, 29.7);
		a *= 0.48;
	}
	return v;
}

// World-space triplanar rising noise so every 3D mob model gets seamless flames & lightning.
float triplanar_fbm(vec3 p, vec3 n, float scale, float y_scroll) {
	vec3 w = abs(n);
	w = pow(w, vec3(3.0));
	w /= max(w.x + w.y + w.z, 0.001);
	vec2 uv_xy = vec2(p.x * scale, p.y * scale - y_scroll);
	vec2 uv_zy = vec2(p.z * scale, p.y * scale - y_scroll);
	vec2 uv_xz = vec2(p.x * scale, p.z * scale - y_scroll * 0.6);
	return fbm(uv_xy) * w.z + fbm(uv_zy) * w.x + fbm(uv_xz) * w.y;
}

void vertex() {
	v_local_pos = VERTEX;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndotv = clamp(dot(n, v), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 2.3);

	// 1. Rising purple anime flame licking up the silhouette rim & upper shoulders/head
	float flame_n = triplanar_fbm(v_world_pos, v_world_norm, 2.6, TIME * flame_speed);
	float flame_detail = triplanar_fbm(v_world_pos + vec3(4.1, 0.0, 2.3), v_world_norm, 5.4, TIME * (flame_speed * 1.45));
	float up_bias = clamp(v_world_norm.y * 0.45 + 0.55, 0.25, 1.0);
	float flame_field = fresnel * (0.55 + 0.85 * flame_n + 0.35 * flame_detail) * up_bias;

	// Hard cel-shaded flame bands on the silhouette edge
	float rim_deep = smoothstep(0.24, 0.32, flame_field);
	float rim_mid = smoothstep(0.42, 0.50, flame_field);
	float rim_lav = smoothstep(0.64, 0.72, flame_field);
	float rim_hot = smoothstep(0.84, 0.92, flame_field);

	// 2. Crackling electric violet-white lightning veins across the pitch-black body
	float t_step = floor(TIME * lightning_speed);
	float bolt_a = triplanar_fbm(v_world_pos + vec3(t_step * 0.73, 0.0, t_step * 0.41), v_world_norm, 3.8, TIME * 1.1);
	float bolt_b = triplanar_fbm(v_world_pos * 1.7 + vec3(0.0, t_step * 0.59, 0.0), v_world_norm, 4.4, -TIME * 0.8);
	float ridge = 1.0 - abs(bolt_a - 0.5) * 2.0;
	float vein_mask = smoothstep(0.92, 0.965, ridge) * smoothstep(0.36, 0.62, bolt_b);
	float flicker = 0.65 + 0.35 * sin(TIME * 22.0 + v_world_pos.y * 9.0);
	float lightning = vein_mask * flicker;

	// 3. Compose pitch-black obsidian core + cel purple flames + crackling lightning veins
	vec3 col = ink_color.rgb;
	col = mix(col, deep_purple.rgb * 1.35, rim_deep);
	col = mix(col, flame_purple.rgb * (emission_strength * 0.75), rim_mid);
	col = mix(col, lavender_glow.rgb * emission_strength, rim_lav);
	col = mix(col, lightning_hot.rgb * (emission_strength * 1.3), rim_hot);

	// Overlay crackling lightning seams across the dark body
	vec3 bolt_col = mix(flame_purple.rgb, lightning_hot.rgb, smoothstep(0.3, 0.8, lightning));
	col = mix(col, bolt_col * (emission_strength * 1.25), clamp(lightning * 1.4, 0.0, 1.0));

	ALBEDO = col;
}
