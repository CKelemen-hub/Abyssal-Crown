// Vefects - SH_Vefects_VFX_Glass_01 (Unity URP Lit, transparent, specular setup, Amplify Shader Editor), Forward pass.
// Lit glass of the candle jar: a flat color whose opacity goes from opacity_min to opacity_max with a fresnel
// rim (bias + scale * (1 - N.V)^power), so the glass shows at grazing angles and through its reflections.
// The pass is always compiled with _ALPHATEST_ON and the graph keeps the default clip threshold 0.5: fragments
// with an alpha below 0.5 are discarded, as in Unity.
//
// Specular setup: URP's diffuse is albedo * (1 - specular) and the reflectance at normal incidence is the
// specular value. Up to 0.16 (Godot's highest dielectric reflectance) METALLIC 0 + SPECULAR reproduces it
// exactly; above it (the Unity material uses specular 1: a mirror with no diffuse) the extra reflectance comes
// from METALLIC with a white albedo, exact at specular 1 and blended in between.
//
// Vertex data: world position (view direction) and world normal only.
// Render state (blend / cull / depth) is set by the variant .gdshader file that includes this one; lighting is
// Godot's own.

group_uniforms Surface;
uniform float specular = 1.0;
uniform float smoothness = 1.0;
uniform vec4 color01 : source_color = vec4(0.0, 0.0, 0.0, 0.0);
group_uniforms;

group_uniforms Opacity;
uniform float opacity_min = 0.0;
uniform float opacity_max = 1.0;
uniform float fresnel_bias = 0.0;
uniform float fresnel_scale = 1.0;
uniform float fresnel_power = 1.0;
group_uniforms;

// Default alpha clip threshold of the Amplify Lit template.
const float GLASS_ALPHA_CLIP = 0.5;

#include "res://Vefects/Candle VFX/Shared/Shaders/VFX_Unity_Common.gdshaderinc"

void fragment() {
	// Amplify Fresnel node: renormalized world normal, normalized world view direction.
	vec3 camera_pos = vfx_to_unity(INV_VIEW_MATRIX[3].xyz);
	vec3 view_dir = normalize(camera_pos - vfx_world_pos);
	float n_dot_v = dot(normalize(vfx_world_normal), view_dir);
	float fresnel = fresnel_bias + fresnel_scale * vfx_pow(1.0 - n_dot_v, fresnel_power);
	float alpha = clamp(mix(opacity_min, opacity_max, clamp(fresnel, 0.0, 1.0)), 0.0, 1.0);

	if (alpha < GLASS_ALPHA_CLIP) {
		discard;
	}

	// URP specular setup (grey specular color) in Godot's metallic workflow.
	float reflectance = clamp(specular, 0.0, 1.0);
	vec3 diffuse = color01.rgb * (1.0 - reflectance);
	vec3 albedo = diffuse;
	float metallic = 0.0;
	if (reflectance > 0.16) {
		metallic = (reflectance - 0.16) / 0.84;
		albedo = mix(diffuse / max(1.0 - metallic, 1e-4), vec3(1.0), metallic);
	}

	METALLIC = metallic;
	SPECULAR = min(sqrt(reflectance / 0.16), 1.0);
	ROUGHNESS = vfx_urp_roughness(smoothness);
	VFX_OUTPUT(albedo, alpha);
}
