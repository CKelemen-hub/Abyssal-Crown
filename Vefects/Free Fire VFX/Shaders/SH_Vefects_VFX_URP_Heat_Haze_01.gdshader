// Vefects - port of the Amplify shader "SH_Vefects_VFX_URP_Heat_Haze_01" (URP Unlit, Forward pass).
// Screen space distortion: draws the opaque scene (URP Opaque Texture = Godot screen texture: both are captured
// after the opaque pass) displaced by the particle, blended with SrcAlpha OneMinusSrcAlpha.
// The URP asset of the pack downsamples the Opaque Texture 2x (bilinear): every half resolution texel is the mean of
// a 2x2 block and is then sampled bilinearly. vfx_scene_color() reproduces it from the full resolution screen texture.
// Unity screen UVs grow upwards, Godot's downwards: the vertical offset is mirrored.
// Custom vertex streams (Position, Normal, Color, UV, Custom1.xyzw): TEXCOORD0.z = Custom1.x (CUSTOM.z of the
// process shader, first stream value).
shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, fog_disabled, shadows_disabled, skip_vertex_transform;

#include "res://Vefects/Free Fire VFX/Shaders/VFX_Unity_Common.gdshaderinc"

uniform sampler2D texture_map : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
/** Unity _Texture_ST (tiling xy, offset zw). */
uniform vec4 texture_st = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 texture_channel = vec4(0.0, 1.0, 0.0, 0.0);
uniform float distortion_strength = 7.0;
uniform sampler2D dissolve_mask : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 dissolve_uv_s = vec2(0.0, 0.0);
uniform vec2 dissolve_uv_p = vec2(0.0, 0.0);
/** URP Opaque Downsampling: 1 = none, 2 = 2x bilinear. */
uniform int opaque_downsampling = 2;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear, repeat_disable;

vec3 vfx_scene_color(vec2 uv) {
	if (opaque_downsampling <= 1) {
		return textureLod(screen_texture, uv, 0.0).rgb;
	}
	vec2 full = vec2(textureSize(screen_texture, 0));
	vec2 half_size = max(floor(full * 0.5), vec2(1.0));
	vec2 p = clamp(uv, 0.0, 1.0) * half_size - 0.5;
	vec2 i0 = floor(p);
	vec2 fr = p - i0;
	vec2 i1 = min(i0 + 1.0, half_size - 1.0);
	i0 = max(i0, vec2(0.0));
	// Half resolution texel (i, j) = bilinear fetch at the centre of its 2x2 full resolution block.
	vec3 c00 = textureLod(screen_texture, (2.0 * vec2(i0.x, i0.y) + 1.0) / full, 0.0).rgb;
	vec3 c10 = textureLod(screen_texture, (2.0 * vec2(i1.x, i0.y) + 1.0) / full, 0.0).rgb;
	vec3 c01 = textureLod(screen_texture, (2.0 * vec2(i0.x, i1.y) + 1.0) / full, 0.0).rgb;
	vec3 c11 = textureLod(screen_texture, (2.0 * vec2(i1.x, i1.y) + 1.0) / full, 0.0).rgb;
	return mix(mix(c00, c10, fr.x), mix(c01, c11, fr.x), fr.y);
}

void fragment() {
	vec2 uv = vfx_uv;
	float t0z = vfx_streams.x;
	vec2 uv_t = uv * texture_st.xy + texture_st.zw;
	float dot23 = dot(VFX_TEX(texture_map, uv_t), texture_channel);
	vec2 panner52 = TIME * dissolve_uv_p + uv * dissolve_uv_s;
	vec4 t29 = COLOR.a * (clamp(dot23, 0.0, 1.0) * (clamp(VFX_TEX(dissolve_mask, panner52), 0.0, 1.0) + t0z));
	vec2 offset = t29.xy * distortion_strength;
	ALBEDO = vfx_scene_color(SCREEN_UV + vec2(offset.x, -offset.y));
	ALPHA = clamp(t29.r, 0.0, 1.0);
}
