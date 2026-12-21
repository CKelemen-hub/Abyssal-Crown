shader_type spatial;
// Frozen Alps painterly dark-fantasy alpine shader (Concept Map palette):
//   - Desaturated charcoal-slate gothic rock & stonework on cliffs/walls
//   - Cool silver-grey snow drifts resting on upward-facing surfaces (never neon blue, never pure white)
//   - Reserve strong highlights for the braziers and rune markers.

uniform sampler2D snow_albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D snow_normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D snow_roughness_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D snow_height_tex : filter_linear_mipmap, repeat_enable;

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
uniform float ice_roughness_min : hint_range(0.0, 1.0) = 0.46;
uniform float ice_roughness_max : hint_range(0.0, 1.0) = 0.78;
uniform float specular_strength : hint_range(0.0, 1.0) = 0.38;

uniform vec4 rim_color : source_color = vec4(0.42, 0.64, 0.78, 1.0);
uniform vec4 rim_color_b : source_color = vec4(0.18, 0.38, 0.52, 1.0);
uniform vec3 rim_dir = vec3(-0.7, 0.55, 0.45);
uniform float rim_strength = 0.16;

uniform bool paving = false;
uniform bool underground = false;
uniform bool footpath = false;
// Centre in world XZ and half-width in metres. Fade into the surrounding pass.
uniform vec3 snow_patch = vec3(-52.0, 12.0, 7.5);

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

float trail(vec2 p, vec2 a, vec2 b) {
	vec2 line = b - a;
	return length(p - a - line * clamp(dot(p - a, line) / dot(line, line), 0.0, 1.0));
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
	float fine = noise3(v_world_pos * 2.95) - 0.5;
	float drift = drift_n + fine * 0.18 + noise3(v_world_pos * 10.0) * 0.06;
	float coverage = smoothstep(0.79, 1.08, drift + snow_amount * 0.76);
	float snow_mask = smoothstep(snow_slope_min, snow_slope_max, slope_bias) * coverage;
	if (paving) {
		snow_mask = smoothstep(0.74, 0.92, drift) * smoothstep(0.74, 0.95, n_geom.y);
	}

	// A broken line of half-buried pavers runs from the gate to the
	// fork and winds up to the cliffside excavation.
	if (footpath && n_geom.y > 0.9 && v_world_pos.y < 0.1) {
		vec2 p = v_world_pos.xz;
		float d = trail(p, vec2(-47,9), vec2(-39,2));
		d = min(d, trail(p,vec2(-39,2),vec2(-34,1)));
		d = min(d, trail(p,vec2(-39,2),vec2(-45.5,-5)));
		d = min(d, trail(p,vec2(-45.5,-5),vec2(-49,-11.5)));
		d = min(d, trail(p,vec2(-49,-11.5),vec2(-47,-17.5)));
		d = min(d, trail(p,vec2(-47,-17.5),vec2(-44.5,-24)));
		d = min(d, trail(p,vec2(-12,-3.5),vec2(0,-4)));
		d = min(d, trail(p,vec2(0,-4),vec2(11,-7.5)));
		d = min(d, trail(p,vec2(0,-4),vec2(8,5)));
		vec2 tiles = p * vec2(1.05,1.32) + fine * 0.085;
		tiles.x += floor(tiles.y) * 0.5;
		vec2 edge = abs(fract(tiles) - 0.5);
		float mask = 1.0 - smoothstep(0.426,0.49,max(edge.x, edge.y));
		float wear = 1.0 - smoothstep(0.58, 1.72, d + fine + (hash3(vec3(floor(tiles), 5.0))-0.5)*1.5);
		snow_mask *= 1.0 - wear * (0.26 + 0.64 * mask);
	}

	// Desaturate raw ice texture into crisp charcoal-slate alpine rock/flagstone
	vec3 raw_ice = triplanar_rgb(ice_albedo_tex, v_world_pos, w, inv_ice);
	float ice_lum = dot(raw_ice, vec3(0.30, 0.59, 0.11));
	vec3 ice_col = mix(vec3(ice_lum), raw_ice, 0.30) * ice_tint.rgb * 1.45;
	float ice_rough = mix(ice_roughness_min, ice_roughness_max, triplanar_r(ice_roughness_tex, v_world_pos, w, inv_ice));

	vec3 raw_snow = triplanar_rgb(snow_albedo_tex, v_world_pos, w, inv_snow);
	float snow_lum = dot(raw_snow, vec3(0.30, 0.59, 0.11));
	vec3 snow_col = mix(vec3(snow_lum), raw_snow, 0.25) * snow_tint.rgb;
	float snow_rough = mix(snow_roughness_min, snow_roughness_max, triplanar_r(snow_roughness_tex, v_world_pos, w, inv_snow));

	// Fissures and fitted slate share the same alpine rock texture.
	ice_col = vec3(0.068, 0.092, 0.123) * (0.56 + 3.0 * ice_lum + 0.54 * drift_n) * COLOR.rgb + ice_col * 0.26;
	snow_col = vec3(0.54, 0.64, 0.73) * (0.43 + snow_lum * 0.74) * (0.85 + 0.28 * drift_n) + snow_col * 0.22;
	// The courtyard stones sit slightly above the ground. Carry the same
	// snowfield across the seams, leaving the seal and the gate trail clear.
	vec2 local_xz = v_world_pos.xz - snow_patch.xy;
	float border = snow_patch.z - max(abs(local_xz.x), abs(local_xz.y));
	float patch_weight = smoothstep(0.0, 1.65, border) * smoothstep(0.54, 0.95, n_geom.y);
	vec2 wind_slope = vec2(0.0);
	if (patch_weight > 0.0 && (footpath || paving)) {
		vec2 seal = local_xz - vec2(0.0, 0.4);
		float traffic = trail(seal, vec2(0.0), vec2(8.0, -5.2));
		float compaction = 1.0 - smoothstep(0.48, 1.78, traffic + fine * 0.55);
		float apron = smoothstep(2.46, 3.68, length(seal) + fine * 0.25);
		vec2 wind = vec2(0.8, 0.6);
		vec2 crosswind = vec2(-wind.y, wind.x);
		vec2 t = vec2(dot(seal, wind), dot(seal, crosswind));
		t.y += drift_n * 0.74 + fine * 0.11;
		vec2 ripple = texture(snow_normal_tex, t * vec2(0.14, 0.56)).xy * 2.0 - 1.0;
		float crust = texture(snow_height_tex, t * vec2(0.24, 0.46)).r - 0.53;
		float bank = smoothstep(2.9, 5.95, max(abs(seal.x), abs(seal.y)));
		float buildup = drift + 0.38 * bank + 0.58 * crust - 0.36 * compaction;
		float blanket = smoothstep(0.50, 0.78, buildup) * apron;
		snow_mask = mix(snow_mask, blanket, patch_weight);
		float powder = patch_weight * (1.0 - compaction);
		wind_slope = (wind * ripple.x * 0.36 + crosswind * ripple.y) * powder;
		snow_col *= 1.0 + powder * (crust * 0.64 + fine * 0.14) - patch_weight * compaction * 0.18;
		snow_rough = mix(snow_rough, mix(0.88, 0.55, compaction), patch_weight * 0.65);
	}
	vec3 base_albedo = mix(ice_col, snow_col * 0.66, snow_mask);
	float rough = mix(ice_rough, snow_rough, snow_mask);

	vec3 world_n = n_geom;
	if (normal_scale > 0.001) {
		vec3 ice_n = triplanar_world_normal(ice_normal_tex, v_world_pos, n_geom, w, inv_ice, normal_scale);
		if (snow_mask > 0.001) {
			vec3 snow_n = triplanar_world_normal(snow_normal_tex, v_world_pos, n_geom, w, inv_snow, normal_scale * 0.39);
			snow_n.xz += wind_slope * normal_scale;
			world_n = normalize(mix(ice_n, snow_n, snow_mask));
		} else {
			world_n = ice_n;
		}
		NORMAL = normalize(mat3(VIEW_MATRIX) * world_n);
	}

	ALBEDO = base_albedo;
	ROUGHNESS = rough;
	METALLIC = 0.0;
	SPECULAR = mix(specular_strength, specular_strength * 0.45, snow_mask);

	// Frost softens the reflected skylight on exposed edges.
	vec3 view_geom_n = normalize(mat3(VIEW_MATRIX) * n_geom);
	vec3 rim_n = normalize(mix(view_geom_n, NORMAL, 0.42));
	float fresnel = pow(1.0 - clamp(dot(rim_n, VIEW), 0.0, 1.0), 3.0);
	float side = smoothstep(-0.25, 0.35, dot(n_geom, normalize(rim_dir)));
	vec3 glow = mix(rim_color_b.rgb, rim_color.rgb, side) * fresnel * rim_strength;

	glow *= (1.0 - rough * 0.74);

	if (rune_energy > 0.0) {
		float m = texture(rune_mask, UV * rune_uv_scale + rune_uv_offset).r;
		float pulse = 1.0 - rune_pulse * 0.32 * (1.0 + sin(TIME * 2.6));
		glow += rune_color.rgb * m * rune_energy * pulse;
	}
	// A height fog bank keeps the far side visible below the bridge.
	float fog = smoothstep(0.2, 12.0, -v_world_pos.y + drift_n * 1.9);
	// Blend from the open pass into the cutaway ice caves.
	float cave = smoothstep(5.6,11.4,v_world_pos.z)*smoothstep(2.0,6.0,v_world_pos.x);
	if (underground) cave = max(cave,0.83);
	float mineral = clamp(0.45+ice_lum*2.8+fine*.48,0.18,1.45);
	float damp = smoothstep(.26,.66,drift_n+fine*.34);
	vec3 bedrock = vec3(.034,.049,.054)*mineral*mix(.56,1.0,damp);
	float pocket = min(length(v_world_pos.xz-vec2(13.,21.)),length(v_world_pos.xz-vec2(41.5,24.)));
	bedrock *= mix(.64,1.0,1.0-smoothstep(2.,9.,pocket));
	ALBEDO = mix(ALBEDO,bedrock,cave);
	ROUGHNESS = mix(ROUGHNESS,.50+.34*damp,cave);
	SPECULAR = mix(SPECULAR,.16,cave);
	glow *= 1.0-cave*.86;
	if (cave > .01) {
		NORMAL = normalize(mix(NORMAL,view_geom_n,cave*.38));
		glow += bedrock*vec3(.032,.072,.102)*cave;
	}
	fog *= 1.0-cave;
	ALBEDO *= 1.0 - fog;
	EMISSION = mix(glow, vec3(0.19, 0.26, 0.33) * (1.0 + (drift_n - 0.5) * (1.0 - fog)), fog);
}
