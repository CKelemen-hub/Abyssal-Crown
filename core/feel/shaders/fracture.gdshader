// A crack in the air: a thin dark slit with white-hot lips and a coloured
// glow fading out to the sides. UV.x runs along the crack, UV.y across it
// (0.5 = the slit).
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 slit_color : source_color = vec4(0.02, 0.03, 0.045, 1.0);
uniform vec4 lip_color : source_color = vec4(0.92, 1.0, 0.98, 1.0);
uniform vec4 glow_color : source_color = vec4(0.31, 0.86, 0.78, 1.0);
uniform float energy = 3.0;
// Width of the dark slit and of the white lips, as fractions of the half-width.
uniform float slit = 0.12;
uniform float lip = 0.16;
uniform float reveal = 1.0;
uniform float fade = 1.0;
// Extra brightness for the moment it shatters.
uniform float flash = 0.0;
// Optional starry cosmic nebula texture revealed inside the dark void interior.
uniform sampler2D nebula_tex : source_color, hint_default_black, repeat_enable, filter_linear_mipmap;
uniform float use_nebula = 0.0;

void fragment() {
	if (UV.x > reveal) {
		discard;
	}
	float c = abs(UV.y - 0.5) * 2.0;
	// Pointed ends.
	float ends = smoothstep(0.0, 0.08, UV.x) * (1.0 - smoothstep(0.92, 1.0, UV.x));
	float s = slit * ends;
	float l = (slit + lip) * ends;
	float aa = fwidth(c) * 1.2;
	float slit_mask = 1.0 - smoothstep(s - aa, s + aa, c);
	float lip_mask = (1.0 - smoothstep(l - aa, l + aa, c)) * (1.0 - slit_mask);
	float glow = pow(1.0 - clamp(c, 0.0, 1.0), 3.0) * ends * (1.0 - slit_mask - lip_mask);
	float shimmer = 0.85 + 0.15 * sin(TIME * 40.0 + UV.x * 30.0);
	vec3 void_rgb = slit_color.rgb;
	if (use_nebula > 0.5) {
		vec2 neb_uv1 = vec2(UV.x * 1.35, UV.y * 0.85) + VIEW.xy * 0.12 + vec2(TIME * 0.03, -TIME * 0.018);
		vec2 neb_uv2 = vec2(UV.x * 0.85, UV.y * 0.65) + VIEW.xy * 0.22 + vec2(-TIME * 0.015, TIME * 0.022);
		vec3 neb = texture(nebula_tex, neb_uv1).rgb * 0.72 + texture(nebula_tex, neb_uv2).rgb * 0.42;
		float lum = dot(neb, vec3(0.299, 0.587, 0.114));
		vec3 cosmic_tint = mix(glow_color.rgb, lip_color.rgb, smoothstep(0.45, 0.85, lum));
		vec3 neb_lit = neb * mix(vec3(1.0), cosmic_tint * 1.35, 0.35) * (0.95 + flash * 0.4);
		float inner_depth = 1.0 - smoothstep(0.0, max(s, 0.001), c);
		void_rgb = mix(slit_color.rgb, slit_color.rgb + neb_lit * (0.65 + 0.55 * inner_depth), 0.92);
	}
	vec3 col = void_rgb * slit_mask
		+ lip_color.rgb * energy * (1.0 + flash) * lip_mask * shimmer
		+ glow_color.rgb * energy * (0.8 + flash) * glow;
	float alpha = max(max(slit_mask * slit_color.a, lip_mask), glow * 0.9);
	ALBEDO = col / max(alpha, 0.001);
	ALPHA = clamp(alpha * fade, 0.0, 1.0);
}
