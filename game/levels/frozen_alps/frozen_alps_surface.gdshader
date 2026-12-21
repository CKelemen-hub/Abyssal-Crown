shader_type spatial;
// Frozen Alps painterly dark-fantasy alpine shader (Concept Map palette):
//   - Desaturated charcoal-slate gothic rock & stonework on cliffs/walls
//   - Cool silver-grey snow drifts resting on upward-facing surfaces (never neon blue, never pure white)
//   - Soft painterly anime cel shading so warm amber torches AND cold cyan crystals pop cleanly!

uniform sampler2D snow_albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D snow_normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D snow_roughness_tex : hint_default_white, filter_linear_mipmap, repeat_enable;

uniform sampler2D ice_albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D ice_normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D ice_roughness_tex : hint_default_white, filter_linear_mipmap, repeat_enable;

uniform vec4 snow_tint : source_color = vec4(0.56, 0.64, 0.72, 1.0);
uniform vec4 ice_tint : source_color = vec4(0.18, 0.23, 0.29, 1.0);
uniform float snow_tile = 5.5;
uniform float ice_tile = 4.2;
uniform float snow_amount : hint_range(0.0, 1.0) = 0.72;
uniform float snow_slope_min : hint_range(-1.0, 1.0) = 0.42;
uniform float snow_slope_max : hint_range(-1.0, 1.0) = 0.78;
uniform float normal_scale : hint_range(0.0, 3.0) = 1.25;

uniform float snow_roughness_min : hint_range(0.0, 1.0) = 0.64;
uniform float snow_roughness_max : hint_range(0.0, 1.0) = 0.94;
uniform float ice_roughness_min : hint_range(0.0, 1.0) = 0.34;
uniform float ice_roughness_max : hint_range(0.0, 1.0) = 0.78;
uniform float specular_strength : hint_range(0.0, 1.0) = 0.38;

uniform vec4 rim_color : source_color = vec4(0.42, 0.64, 0.78, 1.0);
uniform vec4 rim_color_b : source_color = vec4(0.18, 0.38, 0.52, 1.0);
uniform vec3 rim_dir = vec3(-0.7, 0.55, 0.45);
uniform float rim_strength = 0.16;
uniform float shadow_floor : hint_range(0.0, 1.0) = 0.30;
uniform vec4 shadow_tint : source_color = vec4(0.08, 0.11, 0.16, 1.0);

uniform sampler2D rune_mask : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec4 rune_color : source_color = vec4(0.24, 0.88, 1.0, 1.0);
uniform float rune_energy = 0.0;
uniform vec2 rune_uv_scale = vec2(1.0, 1.0);
uniform vec2 rune_uv_offset = vec2(0.0, 0.0);
uniform float rune_pulse = 0.0;

varying vec3 v_world_pos;
varying vec3 v_world_norm;

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise3(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(
			mix(hash3(i), hash3(i + vec3(1.0, 0.0, 0.0)), f.x),
			mix(hash3(i + vec3(0.0, 1.0, 0.0)), hash3(i + vec3(1.0, 1.0, 0.0)), f.x),
			f.y
		),
		mix(
			mix(hash3(i + vec3(0.0, 0.0, 1.0)), hash3(i + vec3(1.0, 0.0, 1.0)), f.x),
			mix(hash3(i + vec3(0.0, 1.0, 1.0)), hash3(i + vec3(1.0, 1.0, 1.0)), f.x),
			f.y
		),
		f.z
	);
}

vec3 unpack_normal_scaled(vec3 nm, float scale) {
	vec3 n = nm * 2.0 - 1.0;
	n.xy *= scale;
	return normalize(n);
}

vec3 triplanar_rgb(sampler2D tex, vec3 pos, vec3 w, float inv_tile) {
	vec3 cx = texture(tex, pos.zy * inv_tile).rgb;
	vec3 cy = texture(tex, pos.xz * inv_tile).rgb;
	vec3 cz = texture(tex, pos.xy * inv_tile).rgb;
	return cx * w.x + cy * w.y + cz * w.z;
}

float triplanar_r(sampler2D tex, vec3 pos, vec3 w, float inv_tile) {
	float cx = texture(tex, pos.zy * inv_tile).r;
	float cy = texture(tex, pos.xz * inv_tile).r;
	float cz = texture(tex, pos.xy * inv_tile).r;
	return cx * w.x + cy * w.y + cz * w.z;
}

vec3 triplanar_world_normal(sampler2D ntex, vec3 pos, vec3 n_w, vec3 w, float inv_tile, float scale) {
	vec3 tx = unpack_normal_scaled(texture(ntex, pos.zy * inv_tile).rgb, scale);
	vec3 ty = unpack_normal_scaled(texture(ntex, pos.xz * inv_tile).rgb, scale);
	vec3 tz = unpack_normal_scaled(texture(ntex, pos.xy * inv_tile).rgb, scale);
	vec3 nx = vec3(tx.xy + n_w.zy, abs(tx.z) * n_w.x).zyx;
	vec3 ny = vec3(ty.xy + n_w.xz, abs(ty.z) * n_w.y).xzy;
	vec3 nz = vec3(tz.xy + n_w.xy, abs(tz.z) * n_w.z);
	return normalize(nx * w.x + ny * w.y + nz * w.z);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n_geom = normalize(v_world_norm);
	vec3 w = pow(abs(n_geom), vec3(6.0));
	w /= max(w.x + w.y + w.z, 0.001);

	float inv_snow = 1.0 / max(snow_tile, 0.001);
	float inv_ice = 1.0 / max(ice_tile, 0.001);

	float drift_n = noise3(v_world_pos * 0.18) * 0.62 + noise3(v_world_pos * 0.54 + vec3(4.1, 1.7, 9.2)) * 0.38;
	float slope_bias = n_geom.y + (drift_n - 0.50) * 0.44;
	float snow_mask = smoothstep(snow_slope_min, snow_slope_max, slope_bias) * snow_amount;

	// Desaturate raw ice texture into crisp charcoal-slate alpine rock/flagstone
	vec3 raw_ice = triplanar_rgb(ice_albedo_tex, v_world_pos, w, inv_ice);
	float ice_lum = dot(raw_ice, vec3(0.30, 0.59, 0.11));
	vec3 ice_col = mix(vec3(ice_lum), raw_ice, 0.30) * ice_tint.rgb * 1.45;
	float ice_rough = mix(ice_roughness_min, ice_roughness_max, triplanar_r(ice_roughness_tex, v_world_pos, w, inv_ice));

	vec3 raw_snow = triplanar_rgb(snow_albedo_tex, v_world_pos, w, inv_snow);
	float snow_lum = dot(raw_snow, vec3(0.30, 0.59, 0.11));
	vec3 snow_col = mix(vec3(snow_lum), raw_snow, 0.25) * snow_tint.rgb;
	float snow_rough = mix(snow_roughness_min, snow_roughness_max, triplanar_r(snow_roughness_tex, v_world_pos, w, inv_snow));

	vec3 base_albedo = mix(ice_col, snow_col, snow_mask);
	float rough = mix(ice_rough, snow_rough, snow_mask);

	vec3 world_n = n_geom;
	if (normal_scale > 0.001) {
		vec3 ice_n = triplanar_world_normal(ice_normal_tex, v_world_pos, n_geom, w, inv_ice, normal_scale);
		if (snow_mask > 0.001) {
			vec3 snow_n = triplanar_world_normal(snow_normal_tex, v_world_pos, n_geom, w, inv_snow, normal_scale * 0.78);
			world_n = normalize(mix(ice_n, snow_n, snow_mask));
		} else {
			world_n = ice_n;
		}
		NORMAL = normalize(mat3(VIEW_MATRIX) * world_n);
	}

	ALBEDO = base_albedo;
	ROUGHNESS = rough;
	METALLIC = mix(0.08, 0.0, snow_mask);
	SPECULAR = mix(specular_strength, specular_strength * 0.45, snow_mask);

	// Subtle cool alpine rim + pinpoint frost micro-sparkles
	vec3 view_geom_n = normalize(mat3(VIEW_MATRIX) * n_geom);
	vec3 rim_n = normalize(mix(view_geom_n, NORMAL, 0.42));
	float fresnel = pow(1.0 - clamp(dot(rim_n, VIEW), 0.0, 1.0), 3.0);
	float side = smoothstep(-0.25, 0.35, dot(n_geom, normalize(rim_dir)));
	vec3 glow = mix(rim_color_b.rgb, rim_color.rgb, side) * fresnel * rim_strength;

	vec3 sp_grid = v_world_pos * 28.0;
	vec3 sp_cell = floor(sp_grid);
	vec3 sp_frac = fract(sp_grid) - 0.5;
	float sp_rnd = hash3(sp_cell);
	float sp_dot = smoothstep(0.16, 0.02, length(sp_frac)) * step(0.972, sp_rnd);
	glow += vec3(0.70, 0.88, 1.0) * sp_dot * snow_mask * (0.35 + 0.65 * sin(TIME * 4.0 + sp_rnd * 90.0)) * 0.65;

	if (rune_energy > 0.0) {
		float m = texture(rune_mask, UV * rune_uv_scale + rune_uv_offset).r;
		float pulse = 1.0 - rune_pulse * 0.32 * (1.0 + sin(TIME * 2.6));
		glow += rune_color.rgb * m * rune_energy * pulse;
	}
	EMISSION = glow;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float band_main = smoothstep(-0.18, 0.26, ndl);
	float band_hi = smoothstep(0.50, 0.76, ndl);
	float cel = mix(shadow_floor, 1.0, band_main * 0.84 + band_hi * 0.16);
	vec3 shadow_col = shadow_tint.rgb + vec3(0.14, 0.18, 0.24);
	vec3 lit_tint = mix(shadow_col, vec3(0.96, 0.98, 1.0), band_main);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * cel * lit_tint;

	vec3 half_vec = normalize(LIGHT + VIEW);
	float ndh = max(dot(NORMAL, half_vec), 0.0);
	float spec_power = mix(64.0, 12.0, ROUGHNESS);
	float spec = pow(ndh, spec_power) * (1.0 - ROUGHNESS) * SPECULAR_AMOUNT;
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * spec * max(band_main, 0.15);
}
