// AAA Armored Storm Dragon PBR Shader:
// 100% solid, opaque, lit PBR dragon scales sampling 4K armored-dragon-scales
// maps (albedo, tangent-space normal, roughness, metallic) with dark obsidian-slate
// to deep storm-navy metallic scale plates and electric-cyan energy crackling
// purely in EMISSION (deep scale cracks, emission map, and crisp Fresnel rim).
shader_type spatial;
render_mode cull_back, depth_draw_opaque;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D emission_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D roughness_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D metallic_tex : filter_linear_mipmap, repeat_enable;
uniform float use_textures = 0.0;
uniform float use_pbr_scales = 0.0;
uniform vec2 scale_uv = vec2(2.5, 2.5);

uniform vec4 body_color : source_color = vec4(0.0, 0.78, 0.85, 1.0);
uniform vec4 edge_color : source_color = vec4(0.75, 0.98, 1.0, 1.0);
uniform vec4 accent_color : source_color = vec4(0.14, 0.36, 0.92, 1.0);
uniform float energy = 1.15;
uniform float scales = 42.0;
uniform float fade = 1.0;

void fragment() {
	// Clean alpha-scissor dissolve only when fading out; 100% solid opaque while active.
	if (fade < 0.99) {
		float d = fract(sin(dot(floor(UV * 64.0), vec2(12.9898, 78.233))) * 43758.5453);
		if (d > fade) {
			discard;
		}
	}

	vec2 suv = use_pbr_scales > 0.5 ? UV * scale_uv : UV;
	float facing = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float rim = pow(1.0 - facing, 2.4);
	float flow = 0.86 + 0.14 * sin(UV.x * 16.0 - TIME * 6.5);

	vec3 base_albedo = vec3(0.08, 0.16, 0.24);
	vec3 em_col = vec3(0.0);
	float rough_out = 0.42;
	float metal_out = 0.55;

	if (use_textures > 0.5 && use_pbr_scales > 0.5) {
		vec3 raw_albedo = texture(albedo_tex, suv).rgb;
		float lum = dot(raw_albedo, vec3(0.299, 0.587, 0.114));
		float plate = smoothstep(0.08, 0.62, lum);

		// Hard armored obsidian-slate crevices to deep storm-navy/teal raised scale plates,
		// directly modulated by 4K raw_albedo detail so every scratch, bevel, and ridge reads.
		vec3 armored_tint = mix(vec3(0.04, 0.07, 0.12), vec3(0.14, 0.36, 0.46), plate);
		vec3 tex_detail = mix(vec3(0.55), raw_albedo * 1.45, 0.72);
		base_albedo = armored_tint * tex_detail;

		NORMAL_MAP = texture(normal_tex, suv).rgb;
		NORMAL_MAP_DEPTH = 2.0;
		rough_out = clamp(texture(roughness_tex, suv).r * 0.85, 0.15, 0.85);
		metal_out = clamp(texture(metallic_tex, suv).r * 0.9 + 0.25, 0.0, 1.0);

		// Electric-cyan energy strictly in EMISSION: glowing veins in deep cracks,
		// dragon emission map, and crisp Fresnel rim.
		vec3 tex_em = texture(emission_tex, UV).rgb;
		vec3 crack_tint = mix(body_color.rgb, edge_color.rgb, 0.32);
		vec3 rim_tint = mix(body_color.rgb, edge_color.rgb, 0.72);
		em_col += crack_tint * ((1.0 - plate) * 0.85 * flow);
		em_col += tex_em * 0.65 * flow;
		em_col += rim_tint * (rim * 1.15);
	} else if (use_textures > 0.5) {
		vec3 raw_albedo = texture(albedo_tex, UV).rgb;
		vec3 tex_em = texture(emission_tex, UV).rgb;
		base_albedo = mix(vec3(0.05, 0.09, 0.15), raw_albedo * 0.85, 0.8);
		NORMAL_MAP = texture(normal_tex, UV).rgb;
		NORMAL_MAP_DEPTH = 1.6;
		rough_out = 0.38;
		metal_out = 0.5;
		em_col += tex_em * 0.65 * flow;
		em_col += mix(body_color.rgb, edge_color.rgb, 0.72) * (rim * 1.15);
	} else {
		float fin = step(1.0, UV.y);
		vec2 s = vec2(UV.x * scales, UV.y * 9.0);
		s.x += step(1.0, mod(floor(s.y), 2.0)) * 0.5;
		vec2 f = fract(s) - vec2(0.5, 0.0);
		float d = length(f);
		float scallop_line = smoothstep(0.09, 0.01, abs(d - 0.5)) * (1.0 - fin);
		float scallop_shade = smoothstep(0.55, 0.15, d) * (1.0 - fin);
		base_albedo = mix(vec3(0.04, 0.07, 0.12), vec3(0.14, 0.36, 0.46), scallop_shade);
		rough_out = 0.35;
		metal_out = 0.62;
		em_col += body_color.rgb * (scallop_line * 0.85 * flow);
		em_col += mix(body_color.rgb, edge_color.rgb, 0.65) * (fin * 0.85 + rim * 1.15);
	}

	ALBEDO = base_albedo;
	ROUGHNESS = rough_out;
	METALLIC = metal_out;
	EMISSION = em_col * energy;
	ALPHA = 1.0;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
