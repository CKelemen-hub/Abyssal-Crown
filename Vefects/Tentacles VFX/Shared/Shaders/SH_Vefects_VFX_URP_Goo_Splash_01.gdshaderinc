// Vefects - SH_Vefects_VFX_URP_Goo_Splash_01 (Unity URP Lit, specular setup, Amplify Shader Editor), Forward pass.
// Goo splash billboard: a noise texture, slightly distorted by a second panning noise, gives the goo pattern. Its
// green channel blends the three colours (Color 02 -> Color 01, Color 03 on the brightest values), darkens the low
// values, drives the smoothness (Smoothness Min -> Max) and is eroded into the splash shape: the erosion threshold is
// the particle custom data plus a radial term (0.3 * distance from the quad centre), smoothed by erosion_smoothness.
// A hue shift is applied to the final colour. A fresnel term of the (normal mapped) surface tints the emission with
// Color Fresnel.
//
// Lighting: Godot's lights (Unity Lit template). URP specular setup: F0 = the grey `specular`, the diffuse loses that
// energy (albedo * (1 - specular)); Godot SPECULAR = sqrt(F0 / 0.16), METALLIC = 0. The normal texture is used as
// sampled, without unpacking: the graph blends the raw texture rgb with (0, 0, 1) by normal_intensity and writes it
// as the tangent space normal. Godot's NORMAL_MAP rebuilds z from xy, so the normal is built here with the same TBN
// sum URP uses (and the fresnel reads the same, unnormalized, sum). Unity particles get no Tangent stream from the
// splash renderers (Position, Normal, Color, UV, Custom1.xyzw), so on particles the tangent frame collapses and the
// lit normal is the particle normal, as in Unity; regular meshes (VFX_STATIC_MESH) use their tangents.
//
// Vertex streams: TEXCOORD0.xy = particle UV, TEXCOORD0.z = erosion (Custom1.x). The particle color is not read.
// Render state (blend / cull / depth write) is set by the variant .gdshader files that include this one.

group_uniforms Color;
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

group_uniforms Noise;
uniform sampler2D noise_texture : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform ivec3 noise_texture_sampling = ivec3(0, 0, 1);
group_uniforms;

group_uniforms Normal;
// Unity default "white" (not "bump"): the texture is read as plain rgb.
uniform sampler2D noise_texture_normal : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform ivec3 noise_texture_normal_sampling = ivec3(0, 0, 1);
uniform float normal_intensity = 1.0;
group_uniforms;

group_uniforms Distortion;
uniform sampler2D noise_texture_distortion : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform ivec3 noise_texture_distortion_sampling = ivec3(0, 0, 1);
uniform vec4 noise_texture_distortion_scale = vec4(0.5, 0.5, 0.0, 0.0);
uniform vec4 noise_texture_distortion_pan = vec4(-0.05, -0.1, 0.0, 0.0);
uniform float noise_distortion_lerp = 0.03;
group_uniforms;

group_uniforms Fresnel;
uniform float fresnel_scale = 1.0;
uniform float fresnel_power = 3.0;
uniform float fresnel_bias = 0.0;
uniform float erosion_smoothness = 0.1;
group_uniforms;

#include "res://Vefects/Tentacles VFX/Shared/Shaders/VFX_Unity_Common.gdshaderinc"

/** Amplify RGB -> HSV. */
vec3 rgb_to_hsv(vec3 c) {
	vec4 k = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, k.wz), vec4(c.gb, k.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

/** Amplify HSV -> RGB. */
vec3 hsv_to_rgb(vec3 c) {
	vec4 k = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + k.xyz) * 6.0 - k.www);
	return c.z * mix(k.xxx, clamp(p - k.xxx, 0.0, 1.0), c.y);
}

/** Tangent space vector -> view space with the URP TBN sum (TransformTangentToWorld), not normalized. */
vec3 goo_tangent_to_view(vec3 n, vec3 tangent, vec3 binormal, vec3 normal) {
	return tangent * n.x + binormal * n.y + normal * n.z;
}

void fragment() {
	vec2 uv = vfx_tc0.xy;

	// Distortion: a panning noise (green, remapped to [-1, 1]) shifts both uv axes by the same amount.
	vec2 distortion_uv = TIME * noise_texture_distortion_pan.xy + uv * noise_texture_distortion_scale.xy;
	float distortion = mix(-1.0, 1.0, vfx_sample(noise_texture_distortion, distortion_uv, noise_texture_distortion_sampling).g);
	vec2 noise_uv = uv + mix(vec2(0.0), vec2(distortion), noise_distortion_lerp);
	float noise = vfx_sample(noise_texture, noise_uv, noise_texture_sampling).g;

	// Colour: Color 02 -> Color 01 by the noise, Color 03 on the brightest values, darker (x 0.7) on the low ones.
	vec3 color = mix(color02.rgb, color01.rgb, noise);
	color = mix(color, color03.rgb, clamp((noise - 0.9) / 2.0, 0.0, 1.0));
	float highlight = clamp((vfx_pow(noise, 3.0) - 0.5) * 2.0, 0.0, 1.0);
	color = mix(color * 0.7, color, highlight);
	vec3 hsv = rgb_to_hsv(color);
	vec3 base_color = hsv_to_rgb(vec3(hsv.x + hue_shift, hsv.y, hsv.z));

	// Tangent space normal: raw texture rgb blended with the flat normal (no unpacking, as in the graph).
	vec3 normal_ts = mix(vec3(0.0, 0.0, 1.0), vfx_sample(noise_texture_normal, noise_uv, noise_texture_normal_sampling).rgb, normal_intensity);
	vec3 vertex_normal = normalize(NORMAL);
#ifdef VFX_STATIC_MESH
	vec3 normal_view = goo_tangent_to_view(normal_ts, TANGENT, BINORMAL, vertex_normal);
#else
	// Particles carry no Tangent stream in Unity: tangent and bitangent are zero.
	vec3 normal_view = goo_tangent_to_view(normal_ts, vec3(0.0), vec3(0.0), vertex_normal);
#endif

	// Fresnel of the unnormalized normal against the direction to the camera (view space: same dot as world space).
	vec3 view_dir = normalize(-VERTEX);
	float n_dot_v = dot(normal_view, view_dir);
	float fresnel = fresnel_bias + fresnel_scale * pow(max(1.0 - n_dot_v, 0.0001), fresnel_power);
	vec3 emission_color = mix(vec3(0.0), color_fresnel.rgb, clamp(fresnel, 0.0, 1.0)) * emission;

	// Erosion: custom data + radial distance from the quad centre (uv remapped to [-1, 1]) as the threshold.
	float radial = clamp((length(vec2(-1.0) + uv * 2.0) + -0.0) * 0.3, 0.0, 1.0);
	float erosion = vfx_tc0.z + clamp(radial, 0.0, 1.0);
	float opacity = smoothstep(erosion, erosion + erosion_smoothness, noise);

	// URP NormalizeNormalPerPixel; degenerate sums keep the vertex normal.
	NORMAL = dot(normal_view, normal_view) > 1e-12 ? normalize(normal_view) : vertex_normal;

	// URP specular setup: F0 = specular (grey), diffuse = albedo * (1 - specular). Godot: F0 = 0.16 * SPECULAR^2.
	float f0 = specular;
	METALLIC = 0.0;
	SPECULAR = clamp(sqrt(max(f0, 0.0) / 0.16), 0.0, 1.0);
	ROUGHNESS = vfx_urp_roughness(mix(smoothness_min, smoothness_max, highlight));
	EMISSION = emission_color;
	VFX_OUTPUT(base_color * (1.0 - clamp(f0, 0.0, 1.0)), opacity);
}
