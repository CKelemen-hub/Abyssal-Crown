shader_type spatial;
// Hollow Abyss floors, walls, cliffs, arches, and trim (Stitch R-9 art and
// texture board): world-space triplanar 4K PBR albedo, normal, and roughness
// maps with optional dark-teal moss overlay in crevices and wall edges,
// stepped cel light with micro-specular response, and dual rim light (Electric
// Cyan / Toxic Violet) added as emission so silhouettes read in deep shadow.
// An optional rune mask (sampled by UV) glows Electric Cyan for rune doors and
// the arena's rune ring.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float world_tile = 4.5;
uniform bool use_uv = false;
uniform vec4 rim_color : source_color = vec4(0.17, 0.99, 0.98, 1.0);
uniform vec4 rim_color_b : source_color = vec4(0.72, 0.33, 0.97, 1.0);
// World direction the cyan rim comes from; faces turned away get the violet one.
uniform vec3 rim_dir = vec3(-1.0, 0.35, 0.0);
uniform float rim_strength = 0.22;
uniform float shadow_floor = 0.36;

// 4K PBR normal & roughness maps (triplanar world-space or UV).
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D roughness_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float normal_scale : hint_range(0.0, 3.0) = 1.0;
uniform float pbr_uv_scale = 1.0;
uniform float roughness_min : hint_range(0.0, 1.0) = 0.42;
uniform float roughness_max : hint_range(0.0, 1.0) = 0.92;
uniform float specular_strength : hint_range(0.0, 1.0) = 0.32;

// Optional organic moss overlay (tinted into Stitch R-9 Dark Teal).
uniform sampler2D moss_albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D moss_normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float moss_strength : hint_range(0.0, 1.0) = 0.0;
uniform float moss_uv_scale = 0.35;
uniform vec4 moss_tint : source_color = vec4(0.14, 0.44, 0.42, 1.0);

uniform sampler2D rune_mask : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec4 rune_color : source_color = vec4(0.17, 0.99, 0.98, 1.0);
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

// Whiteout triplanar normal mapping: perturbs geometric world normal without
// relying on mesh tangents, returning a normalized world-space normal.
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

	float inv_tile = 1.0 / max(world_tile, 0.001);
	float inv_pbr_tile = inv_tile * pbr_uv_scale;

	vec3 tex_col;
	float rough_sample;
	vec3 world_n = n_geom;

	if (use_uv) {
		tex_col = texture(albedo_tex, UV).rgb;
		rough_sample = texture(roughness_tex, UV * pbr_uv_scale).r;
		vec3 nm_uv = texture(normal_tex, UV * pbr_uv_scale).rgb;
		NORMAL_MAP = nm_uv;
		NORMAL_MAP_DEPTH = normal_scale;
	} else {
		tex_col = triplanar_rgb(albedo_tex, v_world_pos, w, inv_tile);
		rough_sample = triplanar_r(roughness_tex, v_world_pos, w, inv_pbr_tile);
		if (normal_scale > 0.001) {
			world_n = triplanar_world_normal(normal_tex, v_world_pos, n_geom, w, inv_pbr_tile, normal_scale);
		}
	}

	vec3 base_albedo = tex_col * tint.rgb;
	float rough = mix(roughness_min, roughness_max, rough_sample);
	float spec = specular_strength;

	// Optional 4K moss overlay: settles in dark stone crevices on floors and
	// creeps along lower/upper edges of ruined walls & trim.
	if (moss_strength > 0.001) {
		float luma = dot(tex_col, vec3(0.299, 0.587, 0.114));
		float crevice = 1.0 - smoothstep(0.10, 0.42, luma);
		float patch_n = noise3(v_world_pos * 0.42) * 0.65 + noise3(v_world_pos * 1.35 + 7.3) * 0.35;
		float patch_mask = smoothstep(0.36, 0.72, patch_n);

		float up_face = smoothstep(0.45, 0.85, n_geom.y);
		float floor_crevice = up_face * mix(0.28, 1.0, crevice);
		float wall_base = (1.0 - up_face) * (1.0 - smoothstep(0.15, 1.45, max(v_world_pos.y, 0.0)));
		float wall_crevice = (1.0 - up_face) * crevice * 0.55;
		float edge_mask = max(floor_crevice, max(wall_base, wall_crevice));
		float moss_mask = clamp(edge_mask * patch_mask * moss_strength * 1.45, 0.0, 0.85);

		if (moss_mask > 0.001) {
			vec3 moss_raw = triplanar_rgb(moss_albedo_tex, v_world_pos, w, moss_uv_scale);
			float moss_luma = dot(moss_raw, vec3(0.299, 0.587, 0.114));
			// Preserve 4K tactile value variation while locking hue into Hollow Abyss Dark Teal.
			vec3 moss_col = mix(vec3(moss_luma), moss_raw, 0.35) * moss_tint.rgb * 1.45;
			base_albedo = mix(base_albedo, moss_col, moss_mask);
			rough = mix(rough, 0.95, moss_mask);
			spec *= (1.0 - moss_mask * 0.7);
			if (!use_uv && normal_scale > 0.001) {
				vec3 moss_n = triplanar_world_normal(moss_normal_tex, v_world_pos, n_geom, w, moss_uv_scale, normal_scale * 0.85);
				world_n = normalize(mix(world_n, moss_n, moss_mask));
			}
		}
	}

	if (!use_uv && normal_scale > 0.001) {
		NORMAL = normalize(mat3(VIEW_MATRIX) * world_n);
	}

	ALBEDO = base_albedo;
	ROUGHNESS = rough;
	METALLIC = 0.0;
	SPECULAR = spec;

	// Blend geometric and micro-perturbed normal for rim light so silhouettes
	// stay crisp while carved stone bevels catch subtle cyan/violet glints.
	vec3 view_geom_n = normalize(mat3(VIEW_MATRIX) * n_geom);
	vec3 rim_n = normalize(mix(view_geom_n, NORMAL, 0.4));
	float fresnel = pow(1.0 - clamp(dot(rim_n, VIEW), 0.0, 1.0), 3.0);
	float side = smoothstep(-0.25, 0.25, dot(n_geom, normalize(rim_dir)));
	vec3 rim = mix(rim_color_b.rgb, rim_color.rgb, side);
	vec3 glow = rim * fresnel * rim_strength;
	if (rune_energy > 0.0) {
		float m = texture(rune_mask, UV * rune_uv_scale + rune_uv_offset).r;
		float pulse = 1.0 - rune_pulse * 0.35 * (1.0 + sin(TIME * 2.4));
		glow += rune_color.rgb * m * rune_energy * pulse;
	}
	EMISSION = glow;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float band = smoothstep(-0.08, 0.14, ndl);
	float shade = mix(shadow_floor, 1.0, band);
	// Godot applies ALBEDO to DIFFUSE_LIGHT itself afterwards.
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * shade;

	// Subtle micro-specular highlight driven by 4K roughness map.
	vec3 half_vec = normalize(LIGHT + VIEW);
	float ndh = max(dot(NORMAL, half_vec), 0.0);
	float spec_power = mix(64.0, 6.0, ROUGHNESS);
	float spec = pow(ndh, spec_power) * (1.0 - ROUGHNESS) * SPECULAR_AMOUNT;
	spec = mix(spec, smoothstep(0.08, 0.28, spec) * 0.45, 0.35);
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * spec * max(band, 0.15);
}
