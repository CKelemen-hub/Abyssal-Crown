// Vefects - SH_Vefects_Candle_Wax_VC_01 (Unity URP Lit, specular setup, Amplify Shader Editor), Forward pass.
// Opaque lit candle wax, like SH_Vefects_Candle_Wax_01, with the specular and smoothness driven by the red
// channel of the mesh vertex colors: red 1 = specular / smoothness, red 0 = specular_vc / smoothness_vc (the
// glossy melted wax painted on the candle meshes).
//
// The normal is lerp(float3(0, 0, 1), texture rgb, intensity) in tangent space, built from the raw texture
// color (the Unity texture is a regular sRGB texture, not a normal map), then normalized by URP per pixel.
// Direct lighting (URP Lit specular setup + Amplify transmission): SH_Vefects_Candle_Wax_Light.gdshaderinc
// (its own light(); Godot's BACKLIGHT has a different shape, see there).
// Specular setup: URP's diffuse is albedo * (1 - specular) and the reflectance at normal incidence is the
// specular value; the specular values of this shader stay below 0.16, Godot's highest dielectric reflectance,
// so METALLIC 0 + SPECULAR sqrt(specular / 0.16) reproduces it.
//
// Vertex data: TEXCOORD0.xy = mesh UV, COLOR.r = specular / smoothness mask (raw mesh color, as in Unity).
// Mesh tangents for the normal texture.
// Render state is set by the variant .gdshader file that includes this one (the Unity pass hard-codes opaque,
// ZWrite On, Cull Back).

group_uniforms Wax;
uniform vec4 wax_color : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform vec4 wax_sss_color : source_color = vec4(0.2745098, 0.2235294, 0.1960784, 0.0);
uniform float specular = 0.3;
uniform float specular_vc = 0.3;
uniform float smoothness = 0.3;
uniform float smoothness_vc = 1.0;
group_uniforms;

group_uniforms Normal;
uniform sampler2D normal_texture : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform ivec3 normal_texture_sampling = ivec3(0, 0, 1);
uniform float normal_intensity = 0.2;
uniform vec4 normal_uvs = vec4(1.0, 3.0, 0.0, 0.0);
group_uniforms;

#include "res://Vefects/Candle VFX/Shared/Shaders/VFX_Unity_Common.gdshaderinc"
#include "res://Vefects/Candle VFX/Shared/Shaders/SH_Vefects_Candle_Wax_Light.gdshaderinc"

void fragment() {
	// Tangent space normal: the texture color itself, faded towards the flat normal.
	vec3 tex_normal = vfx_sample(normal_texture, vfx_tc0.xy * normal_uvs.xy, normal_texture_sampling).rgb;
	vec3 normal_ts = normalize(mix(vec3(0.0, 0.0, 1.0), tex_normal, normal_intensity));

	// Vertex color red: 0 = melted wax (the VC values), 1 = regular wax.
	float wax_specular = mix(specular_vc, specular, vfx_color.r);
	float wax_smoothness = mix(smoothness_vc, smoothness, vfx_color.r);

	// URP specular setup (grey specular color).
	float diffuse_scale = 1.0 - clamp(wax_specular, 0.0, 1.0);

	ALBEDO = wax_color.rgb * diffuse_scale;
	METALLIC = 0.0;
	SPECULAR = min(sqrt(max(wax_specular, 0.0) / 0.16), 1.0);
	ROUGHNESS = vfx_urp_roughness(wax_smoothness);
	NORMAL_MAP = normal_ts * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;
	// Values of the light() pass (URP roughness = perceptual roughness^2).
	float pr = vfx_urp_roughness(wax_smoothness);
	wax_spec = clamp(wax_specular, 0.0, 1.0);
	wax_roughness2 = max(pr * pr * pr * pr, 6.103515625e-5);
	// URP adds the transmission with the unscaled base color; Godot multiplies DIFFUSE_LIGHT by ALBEDO.
	wax_transmission = wax_sss_color.rgb / max(diffuse_scale, 1e-4);
}
