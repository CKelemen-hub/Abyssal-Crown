// Vefects - port of the Amplify shader "SH_Vefects_VFX_URP_Fire_Flames_01" (URP Unlit, Forward pass).
// Render state of every material of the pack: Blend SrcAlpha OneMinusSrcAlpha, Cull Back, ZWrite Off, ZTest Less.
// The color is not premultiplied and can be far above 1 (HDR, Emissive Intensity); it is clamped at the output
// like Unity's HDR target shown without post processing.
shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, fog_disabled, shadows_disabled, skip_vertex_transform;

#include "res://Vefects/Free Fire VFX/Shaders/VFX_Unity_Common.gdshaderinc"

uniform float emissive_intensity = 1.0;
uniform sampler2D noise_01_texture : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_02_texture : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D color_gradient_mask : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
/** Unity _ColorGradientMask_ST (tiling xy, offset zw). */
uniform vec4 color_gradient_mask_st = vec4(1.0, 1.0, 0.0, 0.0);
uniform sampler2D distortion_mask_texture : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mask_texture : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
/** Erosion gradient, read 0.4 above the quad UV: clamped so the erosion stays at its maximum over the top 40 % of
 * the quad (with repeat it restarts there and cuts the flames with a horizontal line). */
uniform sampler2D texture_sample_2 : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
/** Linear (the scenes convert Unity's sRGB material colors). */
uniform vec4 color_bottom = vec4(1.0, 0.1110, 0.0, 0.0);
uniform vec4 color_top = vec4(1.0, 0.4020, 0.0, 0.0);
uniform sampler2D noise_distortion_texture : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 noise_01_scale = vec2(0.8, 0.8);
uniform vec2 noise_02_scale = vec2(1.0, 1.0);
uniform vec2 noise_distortion_scale = vec2(1.0, 1.0);
uniform vec2 noise_01_speed = vec2(0.5, 0.5);
uniform vec2 noise_02_speed = vec2(-0.2, 0.4);
uniform vec2 mask_scale = vec2(1.0, 1.0);
uniform vec2 mask_offset = vec2(0.0, 0.0);
uniform vec2 noise_distortion_speed = vec2(-0.3, -0.3);
uniform float mask_multiply = 1.0;
uniform float noises_multiply = 5.0;
uniform float mask_power = 1.0;
uniform float noises_power = 1.0;
uniform float distortion_amount = 1.0;
uniform float distortion_mask_intensity = 1.0;
uniform float noises_opacity_boost = 1.0;
uniform float depth_fade = 1.0;
uniform float wind_speed = 1.0;
uniform float dissolve = 0.0;

void fragment() {
	vec2 uv = vfx_uv;
	vec4 vc = vec4(vfx_srgb_to_linear(COLOR.rgb), COLOR.a);

	vec2 uv_cgm = uv * color_gradient_mask_st.xy + color_gradient_mask_st.zw;
	vec4 lerp113 = mix(color_bottom, color_top, VFX_TEX(color_gradient_mask, uv_cgm).r);
	vec2 tc54 = uv + vec2(0.0, 0.4);
	float wind = wind_speed * TIME;
	vec2 panner27 = wind * noise_distortion_speed + uv * noise_distortion_scale;
	float distortion43 = VFX_TEX(noise_distortion_texture, panner27).r * 0.1 * distortion_amount;
	vec2 tc68 = uv * mask_scale + mask_offset;
	vec2 panner47 = wind * noise_01_speed + uv * noise_01_scale;
	vec2 panner45 = wind * noise_02_speed + uv * noise_02_scale;
	float n1 = VFX_TEX(noise_01_texture, panner47 + distortion43).r;
	float n2 = VFX_TEX(noise_02_texture, panner45 + distortion43).r;
	float noises71 = clamp(vfx_pow(n1 * n2, noises_power) * noises_multiply, 0.0, 1.0);
	vec2 tc78 = uv + vec2(0.0, 0.4);
	vec2 mask_uv = VFX_TEX(distortion_mask_texture, tc54).r * (distortion43 * distortion_mask_intensity) + tc68;
	float mask = clamp(vfx_pow(VFX_TEX(mask_texture, mask_uv).r, mask_power) * mask_multiply, 0.0, 1.0);
	float t95 = mask - noises71 * noises_opacity_boost * VFX_TEX(texture_sample_2, tc78).r;

	// The distortion moves the mask lookup up to 0.1 * distortion_amount, so the mask can still be visible at the
	// border of the quad: fade it out over the outer 10 % so the quad's straight edges never show.
	float edge = smoothstep(0.0, 0.1, uv.x) * smoothstep(0.0, 0.1, 1.0 - uv.x)
			* smoothstep(0.0, 0.1, uv.y) * smoothstep(0.0, 0.1, 1.0 - uv.y);
	t95 *= edge;
	float df = vfx_depth_fade(depth_texture, SCREEN_UV, VERTEX, INV_PROJECTION_MATRIX, depth_fade);
	vec4 col = vc * lerp113 * t95 * emissive_intensity;
	ALBEDO = col.rgb;
	ALPHA = clamp(clamp((t95 - dissolve) * df, 0.0, 1.0) * vc.a, 0.0, 1.0);
}
