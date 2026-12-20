// Vefects - SH_Vefects_VFX_URP_Goo_Arm_01 (Unity URP Lit, specular setup, Amplify Shader Editor), Forward pass.
// Goo tentacle arm: an opaque lit surface whose base colour blends three colours by a panning noise (distorted by a
// second panning noise), hue shifted, with a fresnel colour as emission and the same noise as normal map and
// smoothness mask. The vertex offset pushes the surface along the object normal by the same noise, sways it along
// the object y with a sine (masked by a band across UV v, strongest in the middle of the arm), and can collapse the
// arm from its tip (UV v = 1) down to its base: the collapsed vertices go to object position * collapse width
// (-1 = the object origin).
// Vertex data: TEXCOORD0.xy = mesh UV (noise UVs, the WPO band and the collapse), object position / normal (vertex offset).
// Render state (opaque, depth write, back faces culled) is set by the variant .gdshader files that include this one.

group_uniforms surface;
uniform vec4 color01 : source_color = vec4(0.3960784, 0.4352941, 0.09019608, 1.0);
uniform vec4 color02 : source_color = vec4(0.3098039, 0.372549, 0.1294118, 1.0);
uniform vec4 color03 : source_color = vec4(0.9882354, 0.9843138, 0.2705882, 1.0);
uniform vec4 color_fresnel : source_color = vec4(0.08235294, 0.8901961, 0.8313726, 1.0);
uniform float hue_shift = 0.0;
uniform float emission = 0.1;
uniform float specular = 0.01;
uniform float smoothness_min = 0.5;
uniform float smoothness_max = 0.96;
group_uniforms;

group_uniforms noise;
uniform sampler2D noise_texture : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform ivec3 noise_texture_sampling = ivec3(0, 0, 1);
uniform vec4 noise_texture_scale = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 noise_texture_pan = vec4(0.03, -0.1, 0.0, 0.0);
group_uniforms;

group_uniforms normal;
// Sampled as a plain colour texture (Unity default "white"), used as the tangent space normal without unpacking.
uniform sampler2D noise_texture_normal : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform ivec3 noise_texture_normal_sampling = ivec3(0, 0, 1);
uniform float normal_intensity = 1.0;
group_uniforms;

group_uniforms distortion;
uniform sampler2D noise_texture_distortion : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform ivec3 noise_texture_distortion_sampling = ivec3(0, 0, 1);
uniform vec4 noise_texture_distortion_scale = vec4(0.5, 0.5, 0.0, 0.0);
uniform vec4 noise_texture_distortion_pan = vec4(-0.05, -0.1, 0.0, 0.0);
uniform float noise_distortion_lerp = 0.03;
group_uniforms;

group_uniforms fresnel;
uniform float fresnel_scale = 1.0;
uniform float fresnel_power = 3.0;
uniform float fresnel_bias = 0.0;
group_uniforms;

group_uniforms vertex_offset;
uniform float wpo_intensity1 = 0.1;
uniform float wpo_sine_time = 1.0;
uniform float wpo_sine_intensity = 0.333;
uniform float wpo_min = -0.3;
uniform float wpo_max = 0.3;
uniform float wpo_band_erosion = 0.0;
uniform float wpo_band_erosion_smoothness = 1.0;
uniform float wpo_collapse_width = -1.0;
uniform float wpo_collapse_lerp : hint_range(0.0, 1.0) = 0.0;
group_uniforms;

/** Mip 0 sample (HLSL tex2Dlod) with a Unity UV and the Unity import settings of the bound texture, like vfx_sample
 *  (declared before the common include, so it converts sRGB itself with the same formula). */
vec4 goo_sample_lod(sampler2D tex, vec2 uv_unity, ivec3 s) {
	vec2 uv = uv_unity;
	if (s.x != 0 || s.y != 0) {
		vec2 h = 0.5 / vec2(textureSize(tex, 0));
		if (s.x != 0) {
			uv.x = clamp(uv.x, h.x, 1.0 - h.x);
		}
		if (s.y != 0) {
			uv.y = clamp(uv.y, h.y, 1.0 - h.y);
		}
	}
	vec4 c = textureLod(tex, vec2(uv.x, 1.0 - uv.y), 0.0);
	if (s.z != 0) {
		c.rgb = mix(c.rgb / 12.92, pow((c.rgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c.rgb));
	}
	return c;
}

/** Distorted noise UV: the noise UV panned over time plus the second, panning distortion noise remapped to -1..1. */
vec2 goo_noise_uv(vec2 uv, float distortion_g) {
	vec2 noise_uv = TIME * noise_texture_pan.xy + uv * noise_texture_scale.xy;
	float distortion = mix(-1.0, 1.0, distortion_g);
	return noise_uv + mix(vec2(0.0), vec2(distortion), noise_distortion_lerp);
}

vec2 goo_distortion_uv(vec2 uv) {
	return TIME * noise_texture_distortion_pan.xy + uv * noise_texture_distortion_scale.xy;
}

#define VFX_VERTEX_OFFSET
vec3 vfx_vertex_offset(vec3 object_pos, vec3 object_normal, vec4 tc0, vec4 tc1, vec4 tc2, vec4 color) {
	vec2 uv = tc0.xy;
	float distortion_g = goo_sample_lod(noise_texture_distortion, goo_distortion_uv(uv), noise_texture_distortion_sampling).g;
	float noise_g = goo_sample_lod(noise_texture, goo_noise_uv(uv, distortion_g), noise_texture_sampling).g;
	float push = mix(wpo_min, wpo_max, noise_g);
	vec3 offset = object_normal * (push * wpo_intensity1);

	// Band across v: (1 - v) * v (both to the power of 1) * 3, then eroded with a smoothstep.
	float band = clamp(clamp(abs(1.0 - uv.y), 0.0, 1.0) * clamp(abs(uv.y), 0.0, 1.0), 0.0, 1.0);
	float band_mask = clamp(smoothstep(wpo_band_erosion, wpo_band_erosion + wpo_band_erosion_smoothness, clamp(band * 3.0, 0.0, 1.0)), 0.0, 1.0);

	// Sine sway along the object y axis, the sine remapped from -1..1 to -1..-0.1, masked by the band.
	float sine = -1.0 + (sin(TIME * wpo_sine_time) - -1.0) * (-0.1 - -1.0) / (1.0 - -1.0);
	offset.y += sine * wpo_sine_intensity * band_mask;

	// Collapse: collapse lerp 0..1 remapped to -1..1 and added to 1 - v; where the sum is below 1 the offset moves
	// towards object position * collapse width.
	float collapse = clamp((1.0 - uv.y) + (-1.0 + (wpo_collapse_lerp - 0.0) * (1.0 - -1.0) / (1.0 - 0.0)), 0.0, 1.0);
	return mix(object_pos * wpo_collapse_width, offset, collapse);
}

/** Amplify RGB to HSV / HSV to RGB nodes. */
vec3 goo_rgb_to_hsv(vec3 c) {
	vec4 k = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, k.wz), vec4(c.gb, k.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 goo_hsv_to_rgb(vec3 c) {
	vec4 k = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + k.xyz) * 6.0 - k.www);
	return c.z * mix(k.xxx, clamp(p - k.xxx, 0.0, 1.0), c.y);
}

#include "res://Vefects/Tentacles VFX/Shared/Shaders/VFX_Unity_Common.gdshaderinc"

void fragment() {
	vec2 uv = vfx_tc0.xy;
	float distortion_g = vfx_sample(noise_texture_distortion, goo_distortion_uv(uv), noise_texture_distortion_sampling).g;
	vec2 noise_uv = goo_noise_uv(uv, distortion_g);
	float noise_g = vfx_sample(noise_texture, noise_uv, noise_texture_sampling).g;

	// Base colour: colour 02 -> 01 by the noise, colour 03 on the top 10 % of it, darkened (x 0.7) where the cubed
	// noise is low, then hue shifted.
	vec3 base = mix(color02.rgb, color01.rgb, noise_g);
	base = mix(base, color03.rgb, clamp((noise_g - 0.9) / 2.0, 0.0, 1.0));
	float bright = clamp((vfx_pow(noise_g, 3.0) - 0.5) * 2.0, 0.0, 1.0);
	base = mix(base * 0.7, base, bright);
	vec3 hsv = goo_rgb_to_hsv(base);
	vec3 albedo = goo_hsv_to_rgb(vec3(hsv.x + hue_shift, hsv.y, hsv.z));

	// Tangent space normal: the raw texture colour blended from (0, 0, 1) by the intensity (no unpacking).
	vec3 normal_ts = mix(vec3(0.0, 0.0, 1.0), vfx_sample(noise_texture_normal, noise_uv, noise_texture_normal_sampling).rgb, normal_intensity);
	// Tangent -> view space with the interpolated frame (URP TransformTangentToWorld); view space dot products equal
	// the world space ones of the graph.
	vec3 normal_vs = TANGENT * normal_ts.x + BINORMAL * normal_ts.y + NORMAL * normal_ts.z;

	// Fresnel of the (unnormalized) normal mapped normal, as emission.
	vec3 view_dir = normalize(-VERTEX);
	float n_dot_v = dot(normal_vs, view_dir);
	float fresnel = fresnel_bias + fresnel_scale * pow(max(1.0 - n_dot_v, 0.0001), fresnel_power);
	vec3 emission_color = mix(vec3(0.0), color_fresnel.rgb, clamp(fresnel, 0.0, 1.0)) * emission;

	// URP specular setup: F0 = specular (grey), diffuse = albedo * (1 - specular). Godot: F0 = 0.16 * SPECULAR^2.
	float f0 = specular;
	NORMAL = normalize(normal_vs);
	METALLIC = 0.0;
	SPECULAR = clamp(sqrt(max(f0, 0.0) / 0.16), 0.0, 1.0);
	ROUGHNESS = vfx_urp_roughness(mix(smoothness_min, smoothness_max, bright));
	EMISSION = emission_color;
	ALBEDO = albedo * (1.0 - clamp(f0, 0.0, 1.0));
}
