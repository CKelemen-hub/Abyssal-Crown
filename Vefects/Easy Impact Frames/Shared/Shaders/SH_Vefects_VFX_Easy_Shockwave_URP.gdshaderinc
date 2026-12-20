// Vefects - SH_Vefects_VFX_Easy_Shockwave_URP (Unity URP Unlit, Amplify Shader Editor), Forward pass.
// Shockwave ring: a tiling base texture, its UV warped by a panned normal-map noise, with a small chromatic
// aberration (R and B sampled at offset UVs), desaturated and tinted by the vertex color. Its intensity comes from an
// intensity mask scrolled along V (per particle offset) and warped by a second noise, eroded per particle with a soft
// edge, sharpened by a power and boosted. The opacity is that intensity times an opacity mask, softened where the
// mesh meets the scene (depth fade).
// Vertex streams: TEXCOORD0.xy = UV, TEXCOORD0.z = intensity mask offset, TEXCOORD0.w = chromatic aberration,
//   TEXCOORD1.x = noise multiplier, TEXCOORD1.y = emissiveness, TEXCOORD1.z = desaturation, TEXCOORD1.w = erosion.
// Vertex color: tint (rgb) and opacity (a).
// Render state (blend / cull) is set by the variant .gdshader files that include this one (the Unity pass always
// culls back faces).

group_uniforms Base;
uniform sampler2D base_texture : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform ivec3 base_texture_sampling = ivec3(0, 0, 1);
/** UV scale (xy) of the base texture. */
uniform vec4 tile_uvs = vec4(1.0, 1.0, 0.0, 0.0);
/** UV pan speed (xy) of the base texture. */
uniform vec4 tile02_uvp = vec4(-0.2, -0.1, 0.0, 0.0);
group_uniforms;

group_uniforms Noise;
uniform sampler2D noise_texture : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform ivec3 noise_texture_sampling = ivec3(0, 0, 1);
uniform vec4 noise01_uvs = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 noise01_uvp = vec4(0.1, 0.3, 0.0, 0.0);
/** Warp of the intensity mask UV (times the per particle noise multiplier). */
uniform float noise01_intensity = -1.0;
uniform sampler2D noise_distortion_texture : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform ivec3 noise_distortion_texture_sampling = ivec3(0, 0, 1);
uniform vec4 noise_dist_uvs = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 noise_dist_uvp = vec4(-0.2, -0.1, 0.0, 0.0);
/** Warp of the base texture UV. */
uniform float noise02_intensity = 1.0;
group_uniforms;

group_uniforms Intensity_Mask;
uniform sampler2D intensity_mask : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform ivec3 intensity_mask_sampling = ivec3(0, 0, 1);
/** Scale (xy) of the V coordinate that scrolls the intensity mask. */
uniform vec4 intensity_mask_uvs = vec4(1.0, 1.0, 0.0, 0.0);
uniform float intensity_mask_power = 1.0;
uniform float intensity_mask_multiply = 1.0;
/** Offset of the intensity mask: blend between custom_offset_base (0) and the per particle stream (1). */
uniform float custom_offset_lerp = 0.0;
uniform float custom_offset_base = 0.0;
uniform float erosion_smoothness = 1.0;
group_uniforms;

group_uniforms Opacity;
uniform sampler2D opacity_mask : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform ivec3 opacity_mask_sampling = ivec3(0, 0, 1);
uniform vec4 opacity_mask_st = vec4(1.0, 1.0, 0.0, 0.0);
uniform float opacity_multiply = 1.0;
/** Depth fade distance (soft intersection with the scene). */
uniform float depth_fade = 0.0;
group_uniforms;

const vec3 LUMINANCE = vec3(0.299, 0.587, 0.114);

/** Unity UnpackNormalScale(texel, 1).xy (UnpackNormalmapRGorAG: reads both the BC5 RG and the DXT5nm AG layouts;
 *  for a plain RGB normal map with opaque alpha it is rg * 2 - 1). */
vec2 shockwave_unpack_normal_xy(vec4 packed_normal) {
	packed_normal.a *= packed_normal.r;
	return packed_normal.ag * 2.0 - 1.0;
}

#include "res://Vefects/Easy Impact Frames/Shared/Shaders/VFX_Unity_Common.gdshaderinc"

void fragment() {
	vec2 uv = vfx_tc0.xy;
	float mask_offset = vfx_tc0.z;
	float aberration = vfx_tc0.w * 0.001;
	float noise_multiplier = vfx_tc1.x;
	float emissiveness = vfx_tc1.y;
	float desaturation = clamp(vfx_tc1.z, 0.0, 1.0);
	float erosion = vfx_tc1.w;

	// Base texture warped by the normal-map noise, with chromatic aberration.
	vec2 warp_uv = TIME * noise_dist_uvp.xy + uv * noise_dist_uvs.xy;
	vec2 warp = (shockwave_unpack_normal_xy(vfx_sample(noise_distortion_texture, warp_uv, noise_distortion_texture_sampling)) - 0.5) * 2.0;
	vec2 base_uv = warp * noise02_intensity + (TIME * tile02_uvp.xy + uv * tile_uvs.xy);
	vec3 base = vec3(
			vfx_sample(base_texture, base_uv + aberration, base_texture_sampling).r,
			vfx_sample(base_texture, base_uv, base_texture_sampling).g,
			vfx_sample(base_texture, base_uv - aberration, base_texture_sampling).b);
	vec3 desaturated = mix(base, vec3(dot(base, LUMINANCE)), desaturation);

	// Intensity: the mask scrolled along V and warped by the noise, eroded, sharpened and boosted.
	vec2 noise_uv = TIME * noise01_uvp.xy + uv * noise01_uvs.xy;
	float noise = vfx_sample(noise_texture, noise_uv, noise_texture_sampling).r * (noise01_intensity * noise_multiplier);
	float offset = mix(custom_offset_base, mask_offset, custom_offset_lerp);
	vec2 mask_uv = vec2(noise) + (uv.y * intensity_mask_uvs.xy + offset);
	float eroded = smoothstep(erosion, erosion + erosion_smoothness, vfx_sample(intensity_mask, mask_uv, intensity_mask_sampling).g);
	float intensity = clamp(clamp(vfx_pow(eroded, intensity_mask_power), 0.0, 1.0) * intensity_mask_multiply, 0.0, 1.0);

	vec3 color = vfx_color.rgb * ((desaturated * emissiveness) * intensity);

	vec2 opacity_uv = uv * opacity_mask_st.xy + opacity_mask_st.zw;
	float masked = clamp(intensity * vfx_sample(opacity_mask, opacity_uv, opacity_mask_sampling).g, 0.0, 1.0);
	float fade = vfx_depth_fade(SCREEN_UV, VERTEX, INV_PROJECTION_MATRIX, depth_fade);
	float alpha = clamp(clamp(clamp(masked * fade, 0.0, 1.0) * opacity_multiply, 0.0, 1.0) * vfx_color.a, 0.0, 1.0);
	VFX_OUTPUT(color, alpha);
}
