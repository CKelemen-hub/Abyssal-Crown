// Vefects - SH_Vefects_URP_Candle_Flame_01 (Unity URP, Amplify Shader Editor), Forward pass.
// Candle flame: the flame texture is sampled with a panning distortion that fades in along the particle height.
// The red channel of the flame is the opacity; "Is Add" blends the color from the plain particle color (alpha
// blended material) to the flame texture tinted by the particle color (additive material).
// Vertex streams: TEXCOORD0.xy = UV, TEXCOORD0.z = random offset of the distortion pattern. Vertex color.
// Render state (blend / cull) is set by the variant .gdshader files that include this one.

uniform float emissive_multiply = 13.0;
uniform float is_add = 0.0;

group_uniforms Flame;
uniform sampler2D flame_texture : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform ivec3 flame_texture_sampling = ivec3(0, 0, 1);
group_uniforms;

group_uniforms Distortion;
uniform sampler2D distortion_texture : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform ivec3 distortion_texture_sampling = ivec3(0, 0, 1);
uniform vec4 distortion_uv_scale = vec4(0.1, 0.1, 0.0, 0.0);
uniform vec4 distortion_uv_pan = vec4(-0.03, -0.2, 0.0, 0.0);
uniform float distortion_intensity = 0.03;
uniform float vertical_distortion_position = 0.0;
uniform float vertical_distortion_falloff = 1.0;
group_uniforms;

#include "res://Vefects/Candle VFX/Shared/Shaders/VFX_Unity_Common.gdshaderinc"

void fragment() {
	vec2 uv = vfx_tc0.xy;
	float random_offset = vfx_tc0.z;

	// Distortion: panning noise remapped to [-1, 1], strength rising with the height of the quad.
	vec2 distortion_uv = TIME * distortion_uv_pan.xy + uv * distortion_uv_scale.xy;
	vec2 distortion = (vfx_sample(distortion_texture, distortion_uv + random_offset, distortion_texture_sampling).rg - 0.5) * 2.0;
	float vertical_mask = smoothstep(vertical_distortion_position, vertical_distortion_position + vertical_distortion_falloff, uv.y);
	float distortion_amount = clamp(distortion_intensity * clamp(vertical_mask, 0.0, 1.0), 0.0, 1.0);
	vec2 offset = mix(vec2(0.0), distortion, distortion_amount);

	vec3 flame = clamp(vfx_sample(flame_texture, uv + offset, flame_texture_sampling).rgb, 0.0, 1.0);
	vec4 tinted = mix(vfx_color, vec4(flame, 0.0) * vfx_color, is_add);

	vec3 color = (tinted * emissive_multiply).rgb;
	float alpha = flame.x;
	VFX_OUTPUT(color, alpha);
}
