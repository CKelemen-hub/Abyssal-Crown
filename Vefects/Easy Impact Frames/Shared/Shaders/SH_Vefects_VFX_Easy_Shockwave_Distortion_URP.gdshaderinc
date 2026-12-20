// Vefects - SH_Vefects_VFX_Easy_Shockwave_Distortion_URP (Unity URP Unlit, Amplify Shader Editor), Forward pass.
// Shockwave refraction: draws the opaque scene (URP Opaque Texture = Godot screen texture, both captured after the
// opaque pass) shifted on both screen axes by the shockwave's intensity. The intensity is the green channel of a
// tiling base texture (UV warped by a panned normal-map noise) times an intensity mask scrolled along V (per particle
// offset, warped by a second noise), eroded per particle, sharpened by a power and boosted, times an opacity mask,
// softened where the mesh meets the scene (depth fade).
// The URP asset of the pack (PC) downsamples the Opaque Texture 2x (bilinear): shockwave_scene_color() reproduces it.
// Vertex streams: TEXCOORD0.xy = UV, TEXCOORD0.z = intensity mask offset, TEXCOORD0.w = distortion intensity,
//   TEXCOORD1.x = noise multiplier, TEXCOORD1.y = emissiveness, TEXCOORD1.w = erosion.
// Vertex color: opacity (a); the color is the refracted scene.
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
uniform sampler2D noise_distortion_texture : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform ivec3 noise_distortion_texture_sampling = ivec3(0, 0, 1);
uniform vec4 noise_dist_uvs = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 noise_dist_uvp = vec4(-0.2, -0.1, 0.0, 0.0);
/** Warp of the base texture UV. */
uniform float noise02_intensity = 1.0;
group_uniforms;

group_uniforms Distortion;
/** Screen shift of the full intensity (times the per particle distortion intensity). */
uniform float distortion_lerp = 1.0;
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

uniform sampler2D screen_texture : hint_screen_texture, filter_linear, repeat_disable;
/** URP Opaque Downsampling of the original project: 1 = none, 2 = 2x bilinear. */
const int OPAQUE_DOWNSAMPLING = 2;

/** The scene behind the effect at a Godot screen UV, like URP's Opaque Texture: with 2x downsampling every half
 *  resolution texel is the mean of a 2x2 block of the screen, then sampled bilinearly. */
vec3 shockwave_scene_color(vec2 uv) {
	if (OPAQUE_DOWNSAMPLING <= 1) {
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

/** Unity UnpackNormalScale(texel, 1).xy (UnpackNormalmapRGorAG: reads both the BC5 RG and the DXT5nm AG layouts;
 *  for a plain RGB normal map with opaque alpha it is rg * 2 - 1). */
vec2 shockwave_unpack_normal_xy(vec4 packed_normal) {
	packed_normal.a *= packed_normal.r;
	return packed_normal.ag * 2.0 - 1.0;
}

#include "res://Vefects/Easy Impact Frames/Shared/Shaders/VFX_Unity_Common.gdshaderinc"

void fragment() {
	// Amplify grab screen position: on URP it equals the normalized screen position (Unity convention).
	vec2 grab_uv = vfx_screen_uv(SCREEN_UV);
	vec2 uv = vfx_tc0.xy;
	float mask_offset = vfx_tc0.z;
	float distortion_intensity = vfx_tc0.w;
	float noise_multiplier = vfx_tc1.x;
	float emissiveness = vfx_tc1.y;
	float erosion = vfx_tc1.w;

	// Intensity: the mask scrolled along V and warped by the noise, eroded, sharpened and boosted.
	vec2 noise_uv = TIME * noise01_uvp.xy + uv * noise01_uvs.xy;
	float noise = vfx_sample(noise_texture, noise_uv, noise_texture_sampling).r * (noise01_intensity * noise_multiplier);
	float offset = mix(custom_offset_base, mask_offset, custom_offset_lerp);
	vec2 mask_uv = vec2(noise) + (uv.y * intensity_mask_uvs.xy + offset);
	float eroded = smoothstep(erosion, erosion + erosion_smoothness, vfx_sample(intensity_mask, mask_uv, intensity_mask_sampling).g);
	float intensity = clamp(clamp(vfx_pow(eroded, intensity_mask_power), 0.0, 1.0) * intensity_mask_multiply, 0.0, 1.0);

	// Base texture (green) warped by the normal-map noise.
	vec2 warp_uv = TIME * noise_dist_uvp.xy + uv * noise_dist_uvs.xy;
	vec2 warp = (shockwave_unpack_normal_xy(vfx_sample(noise_distortion_texture, warp_uv, noise_distortion_texture_sampling)) - 0.5) * 2.0;
	vec2 base_uv = warp * noise02_intensity + (TIME * tile02_uvp.xy + uv * tile_uvs.xy);
	float base = vfx_sample(base_texture, base_uv, base_texture_sampling).g * emissiveness * intensity;

	vec2 opacity_uv = uv * opacity_mask_st.xy + opacity_mask_st.zw;
	float masked = clamp(intensity * vfx_sample(opacity_mask, opacity_uv, opacity_mask_sampling).g, 0.0, 1.0);
	float fade = vfx_depth_fade(SCREEN_UV, VERTEX, INV_PROJECTION_MATRIX, depth_fade);
	float opacity = clamp(clamp(masked * fade, 0.0, 1.0) * opacity_multiply, 0.0, 1.0);
	float shift = clamp(clamp(base, 0.0, 1.0) * opacity, 0.0, 1.0);

	// Unity screen UVs grow upwards, Godot's downwards: sample at the mirrored v.
	vec2 refracted_uv = grab_uv + mix(vec2(0.0), vec2(shift), distortion_lerp * distortion_intensity);
	vec3 scene = shockwave_scene_color(vec2(refracted_uv.x, 1.0 - refracted_uv.y));
	VFX_OUTPUT(scene, vfx_color.a);
}
