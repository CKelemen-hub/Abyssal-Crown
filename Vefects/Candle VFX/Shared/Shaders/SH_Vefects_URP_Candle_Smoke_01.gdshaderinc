// Vefects - SH_Vefects_URP_Candle_Smoke_01 (Unity URP, Amplify Shader Editor), Forward pass.
// Candle smoke: a panning smoke texture (shifted vertically by a per particle random offset) with a panning
// distortion that fades in along the particle height. Opacity = the smoke eroded by a smoothstep, faded at the
// top and bottom of the quad, times the particle alpha. "Texture Color Intensity" tints the particle color by
// the smoke texture.
// Vertex streams: TEXCOORD0.xy = UV, TEXCOORD0.z = random offset. Vertex color.
// Render state (blend / cull) is set by the variant .gdshader files that include this one.

uniform float emissive_multiply = 1.0;
uniform float texture_color_intensity = 0.0;

group_uniforms Smoke;
uniform sampler2D smoke_texture : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform ivec3 smoke_texture_sampling = ivec3(0, 0, 1);
uniform vec4 smoke_uv_scale = vec4(1.0, 0.2, 0.0, 0.0);
uniform vec4 smoke_uv_pan = vec4(0.0, -0.2, 0.0, 0.0);
group_uniforms;

group_uniforms Distortion;
uniform sampler2D distortion_texture : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform ivec3 distortion_texture_sampling = ivec3(0, 0, 1);
uniform vec4 distortion_uv_scale = vec4(0.1, 0.1, 0.0, 0.0);
uniform vec4 distortion_uv_pan = vec4(-0.03, -0.2, 0.0, 0.0);
uniform float distortion_intensity = 0.03;
uniform float vertical_distortion_position = 0.0;
uniform float vertical_distortion_falloff = 1.0;
uniform float vertical_opacity_position = 0.0;
uniform float vertical_opacity_falloff = 1.0;
uniform float vertical_bot_opacity_position = 0.01;
uniform float vertical_bot_opacity_falloff = 0.2;
uniform float eros = 0.0;
uniform float eros_smooth = 1.0;
group_uniforms;

#include "res://Vefects/Candle VFX/Shared/Shaders/VFX_Unity_Common.gdshaderinc"

void fragment() {
	vec2 uv = vfx_tc0.xy;
	float random_offset = vfx_tc0.z;

	vec2 smoke_uv = TIME * smoke_uv_pan.xy + uv * smoke_uv_scale.xy;

	// Distortion: panning noise remapped to [-1, 1], strength rising with the height of the quad.
	vec2 distortion_uv = TIME * distortion_uv_pan.xy + uv * distortion_uv_scale.xy;
	vec2 distortion = (vfx_sample(distortion_texture, distortion_uv + random_offset, distortion_texture_sampling).rg - 0.5) * 2.0;
	float vertical_mask = smoothstep(vertical_distortion_position, vertical_distortion_position + vertical_distortion_falloff, uv.y);
	float distortion_amount = clamp(distortion_intensity * clamp(vertical_mask, 0.0, 1.0), 0.0, 1.0);
	vec2 offset = mix(vec2(0.0), distortion, distortion_amount);

	vec4 smoke = vfx_sample(smoke_texture, (smoke_uv + vec2(0.0, random_offset)) + offset, smoke_texture_sampling);
	vec4 tinted = mix(vfx_color, vfx_color * vec4(smoke.rgb, 0.0), texture_color_intensity);

	// Opacity: erosion of the smoke, fade towards the top and the bottom of the quad.
	vec3 eroded = smoothstep(vec3(eros), vec3(eros + eros_smooth), smoke.rgb);
	float top_fade = smoothstep(vertical_opacity_position, vertical_opacity_position + vertical_opacity_falloff, 1.0 - uv.y);
	float bottom_fade = smoothstep(vertical_bot_opacity_position, vertical_bot_opacity_position + vertical_bot_opacity_falloff, uv.y);
	float edge_fade = clamp(clamp(top_fade, 0.0, 1.0) * clamp(bottom_fade, 0.0, 1.0), 0.0, 1.0);

	vec3 color = (tinted * emissive_multiply).rgb;
	float alpha = clamp(clamp(clamp(eroded, 0.0, 1.0) * edge_fade, 0.0, 1.0) * vfx_color.a, 0.0, 1.0).x;
	VFX_OUTPUT(color, alpha);
}
