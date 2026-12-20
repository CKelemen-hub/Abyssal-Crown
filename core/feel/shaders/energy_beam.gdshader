// Stylized anime blue-fire + crackling electricity beam shader.
// Combines Vefects Free Fire VFX flame-erosion noise textures with Vefects Zap
// electricity textures scrolling down a 3D beam tube (UV.y = 0 muzzle -> 1 tip).
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D fire_noise_tex : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D distortion_tex : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D electric_tex : source_color, hint_default_black, filter_linear_mipmap, repeat_enable;

uniform vec4 dark_edge_color : source_color = vec4(0.04, 0.08, 0.28, 1.0);
uniform vec4 edge_color : source_color = vec4(0.14, 0.42, 0.98, 1.0);
uniform vec4 core_color : source_color = vec4(0.88, 0.97, 1.0, 1.0);
uniform float energy = 2.6;
uniform float scroll = 5.5;
uniform float fade = 1.0;
// How far the beam has reached (0..1 of its length).
uniform float reach = 1.0;
uniform float erosion : hint_range(0.0, 1.0) = 0.28;
uniform float electric_strength : hint_range(0.0, 4.0) = 2.2;

void fragment() {
	if (UV.y > reach) {
		discard;
	}

	float facing = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float centre = pow(facing, 1.35);

	// 1. Vefects stylized flame distortion + roaring dual-scroll fire noise.
	vec2 dist_uv = vec2(UV.x * 2.0, UV.y * 3.0 - TIME * scroll * 0.45);
	float dist = (texture(distortion_tex, dist_uv).r - 0.5) * 0.16;

	vec2 f_uv1 = vec2(UV.x * 2.0 + dist, UV.y * 4.2 - TIME * scroll * 0.85);
	vec2 f_uv2 = vec2(UV.x * 3.0 - dist * 0.8, UV.y * 6.5 - TIME * scroll * 1.25);
	float fn1 = texture(fire_noise_tex, f_uv1).r;
	float fn2 = texture(fire_noise_tex, f_uv2).r;
	float flame = clamp(fn1 * 0.65 + fn2 * 0.55, 0.0, 1.0);

	// Stepped anime cel erosion so outer edges lick like stylized blue flames.
	float body_mask = smoothstep(erosion, erosion + 0.22, flame * (0.55 + 0.75 * facing));
	float inner_flame = smoothstep(0.38, 0.62, centre * 0.75 + flame * 0.45);
	float hot_core = smoothstep(0.68, 0.86, centre + flame * 0.2);

	// 2. Vefects Zap electricity texture racing along the blue fire torrent.
	vec2 e_uv1 = vec2(UV.y * 2.6 - TIME * scroll * 1.35, fract(UV.x * 2.0 + dist * 1.4));
	vec2 e_uv2 = vec2(UV.y * 4.2 - TIME * scroll * 1.9 + 0.37, fract(UV.x * 3.0 - dist * 1.2));
	float elec = max(texture(electric_tex, e_uv1).r, texture(electric_tex, e_uv2).r * 0.85);
	float bolt = smoothstep(0.28, 0.68, elec);

	// Taper softly at the advancing tip and flare bright right at the dragon muzzle.
	float head_fade = 1.0 - smoothstep(max(reach - 0.07, 0.0), reach, UV.y);
	float along = mix(1.25, 0.88, UV.y) * head_fade;
	float flicker = 0.9 + 0.1 * sin(TIME * 48.0 + UV.y * 18.0);

	// Stepped anime palette: dark navy-indigo flame rim -> electric royal blue -> white-cyan core + zap bolts.
	vec3 col = mix(dark_edge_color.rgb, edge_color.rgb * 1.35, inner_flame);
	col = mix(col, core_color.rgb * 1.6, hot_core);
	col += core_color.rgb * bolt * electric_strength;

	float alpha = clamp((body_mask * 0.92 + bolt * 0.85) * along * fade, 0.0, 1.0);
	if (alpha < 0.03) {
		discard;
	}

	ALBEDO = col * energy * flicker;
	ALPHA = alpha;
}
