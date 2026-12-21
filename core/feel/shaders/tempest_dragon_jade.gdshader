shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque, blend_mix;

// Image 2 Painterly Anime Jade-Teal Storm Dragon shader:
//   - Strictly opaque (solid 3D dragon, zero water translucency)
//   - Crisp 4K triplanar overlapping dragon scales with deep teal-blue crevices
//   - Luminous seafoam-mint top highlights & dark ocean-teal underside shading
//   - Controlled electric sky-blue outer rim + crackling lightning veins

uniform vec4 underside_color : source_color = vec4(0.04, 0.22, 0.36, 1.0);
uniform vec4 mid_teal : source_color = vec4(0.14, 0.76, 0.72, 1.0);
uniform vec4 bright_mint : source_color = vec4(0.56, 0.99, 0.94, 1.0);
uniform vec4 rim_blue : source_color = vec4(0.24, 0.72, 1.0, 1.0);

uniform sampler2D scale_ao_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D scale_normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float use_scales : hint_range(0.0, 1.0) = 1.0;
uniform float scale_tiling : hint_range(0.2, 6.0) = 1.15;
uniform float brightness : hint_range(0.5, 2.5) = 1.18;
uniform float rim_strength : hint_range(0.0, 2.5) = 0.85;
uniform float fade_alpha : hint_range(0.0, 1.0) = 1.0;

varying vec3 v_obj_pos;
varying vec3 v_obj_norm;
varying vec3 v_world_norm;

void vertex() {
	v_obj_pos = VERTEX;
	v_obj_norm = normalize(NORMAL);
	v_world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// Smooth triplanar sample for crisp, distortion-free 4K dragon scales everywhere on the mesh
float sample_triplanar_r(sampler2D tex, vec3 p, vec3 n, float tile) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= max(w.x + w.y + w.z, 0.0001);
	float sx = texture(tex, p.zy * tile).r;
	float sy = texture(tex, p.xz * tile).r;
	float sz = texture(tex, p.xy * tile).r;
	return sx * w.x + sy * w.y + sz * w.z;
}

void fragment() {
	vec3 wn = normalize(v_world_norm);
	// Painterly anime lighting: strong top-front-right light + dark ocean-teal underside contour
	vec3 key_dir = normalize(vec3(0.45, 0.82, 0.35));
	float ndotl = dot(wn, key_dir) * 0.5 + 0.5;
	float up_grad = clamp(wn.y * 0.5 + 0.5, 0.0, 1.0);
	float lit = clamp(ndotl * 0.65 + up_grad * 0.35, 0.0, 1.0);

	// 4K overlapping dragon scales (dark teal lines between scales, luminous jade scale faces!)
	float scale_val = 1.0;
	if (use_scales > 0.5) {
		float raw_ao = sample_triplanar_r(scale_ao_tex, v_obj_pos, v_obj_norm, scale_tiling);
		float raw_n = sample_triplanar_r(scale_normal_tex, v_obj_pos, v_obj_norm, scale_tiling);
		// Crisp anime cel-boosted scale outline contrast (like Image 2's painted scales)
		scale_val = mix(0.30, 1.10, smoothstep(0.30, 0.76, raw_ao * 0.78 + raw_n * 0.22));
	}

	// Base painterly gradient: deep teal-blue underside -> rich jade-teal -> luminous seafoam-mint top
	vec3 col = mix(underside_color.rgb, mid_teal.rgb, smoothstep(0.18, 0.72, lit));
	col = mix(col, bright_mint.rgb, smoothstep(0.72, 0.98, lit) * 0.62);
	col *= scale_val;

	// Subtle crisp electric-blue silhouette rim (thin edge only — keeps dragon solid!)
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float rim = pow(1.0 - ndotv, 2.8);
	col += rim_blue.rgb * rim * rim_strength;

	// Subtle animated electric shimmer pulse racing across the dragon
	float shimmer = 0.94 + 0.06 * sin(TIME * 6.5 + v_obj_pos.x * 2.4 + v_obj_pos.z * 2.4);
	ALBEDO = col * brightness * shimmer;
	ALPHA = fade_alpha;
}
