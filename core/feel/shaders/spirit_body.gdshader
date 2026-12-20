// AAA Painted & Normal-Mapped Spirit Dragon Shader:
// Samples 2K painted scale albedo, tangent-space normal map (for crisp 3D scale
// highlights & stepped anime cel shading), and glowing scale-lip emission mask,
// layered with scrolling head-to-tail energy flow and bright Fresnel rim glow.
shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_opaque, shadows_disabled, fog_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D emission_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float use_textures = 0.0;

uniform vec4 body_color : source_color = vec4(0.0, 0.78, 0.85, 1.0);
uniform vec4 edge_color : source_color = vec4(0.75, 0.98, 1.0, 1.0);
uniform vec4 accent_color : source_color = vec4(0.14, 0.36, 0.92, 1.0);
uniform float energy = 1.15;
uniform float scales = 42.0;
uniform float fade = 1.0;

void fragment() {
	vec3 n_view = normalize(NORMAL);
	if (use_textures > 0.5) {
		vec3 nm = texture(normal_tex, UV).xyz * 2.0 - 1.0;
		n_view = normalize(TANGENT * nm.x + BINORMAL * nm.y + NORMAL * max(nm.z, 0.15));
	}
	float facing = clamp(abs(dot(n_view, VIEW)), 0.0, 1.0);
	float rim = pow(1.0 - facing, 2.3);
	// Stepped anime top-down directional key light + crisp scale specular highlight.
	vec3 key_dir = normalize(vec3(0.35, 0.82, 0.45));
	float ndl = clamp(dot(n_view, key_dir) * 0.5 + 0.5, 0.0, 1.0);
	float cel = mix(0.58, 1.08, smoothstep(0.42, 0.54, ndl));
	vec3 half_v = normalize(key_dir + VIEW);
	float spec = pow(clamp(dot(n_view, half_v), 0.0, 1.0), 18.0);

	float flow = 0.88 + 0.12 * sin(UV.x * 16.0 - TIME * 6.5);
	float head_boost = mix(1.18, 0.82, smoothstep(0.0, 0.95, UV.x));

	vec3 col;
	if (use_textures > 0.5) {
		vec3 tex_col = texture(albedo_tex, UV).rgb;
		vec3 tex_em = texture(emission_tex, UV).rgb;
		col = tex_col * cel;
		col += tex_em * 0.95 * flow;
		col += edge_color.rgb * (spec * 0.55 + rim * 1.65);
	} else {
		float fin = step(1.0, UV.y);
		vec2 s = vec2(UV.x * scales, UV.y * 9.0);
		s.x += step(1.0, mod(floor(s.y), 2.0)) * 0.5;
		vec2 f = fract(s) - vec2(0.5, 0.0);
		float d = length(f);
		float scallop_line = smoothstep(0.09, 0.01, abs(d - 0.5)) * (1.0 - fin);
		float scallop_shade = smoothstep(0.55, 0.15, d) * (1.0 - fin);
		vec3 deep_core = body_color.rgb * vec3(0.06, 0.22, 0.30);
		vec3 mid_teal = body_color.rgb * (0.45 + 0.45 * scallop_shade);
		float spine = smoothstep(0.32, 0.5, abs(fract(UV.y) - 0.5)) * (1.0 - fin);
		col = mix(deep_core, mid_teal, 0.45 + 0.55 * (1.0 - facing)) * cel;
		col = mix(col, accent_color.rgb * 0.95, spine * 0.55);
		col += edge_color.rgb * (scallop_line * 0.65 + rim * 1.85);
		col += mix(body_color.rgb, edge_color.rgb, 0.65) * fin * 0.75;
	}

	ALBEDO = col * energy * head_boost;
	ALPHA = clamp((0.84 + rim * 0.16) * fade, 0.0, 1.0);
}
