// Vefects - SH_Vefects_VFX_Wick_01 (Unity URP Lit, specular setup, Amplify Shader Editor), Forward pass.
// Opaque lit candle wick: a flat wick color whose top glows with the tip color (an emissive band along the
// mesh V coordinate, from tip_position to tip_position + tip_falloff).
// Specular setup: URP's diffuse is albedo * (1 - specular) and the reflectance at normal incidence is the
// specular value (0.03 here, below Godot's highest dielectric reflectance 0.16), so METALLIC 0 + SPECULAR
// sqrt(specular / 0.16) reproduces it.
//
// Vertex data: TEXCOORD0.y = mesh V (0 at the bottom of the wick, 1 at the top).
// Render state is set by the variant .gdshader file that includes this one (the Unity pass hard-codes opaque,
// ZWrite On, Cull Back; the blend / ZWrite floats of the materials are not read); lighting is Godot's own.

group_uniforms Surface;
uniform float specular = 0.03;
uniform float smoothness = 0.0;
uniform vec4 wick_color : source_color = vec4(0.3490196, 0.3176471, 0.3098039, 0.0);
group_uniforms;

group_uniforms Tip;
uniform vec4 tip_color : source_color = vec4(1.0, 0.5372549, 0.0, 0.0);
uniform float emissive_intensity = 13.0;
uniform float tip_position = 0.8;
uniform float tip_falloff = 0.1;
group_uniforms;

#include "res://Vefects/Candle VFX/Shared/Shaders/VFX_Unity_Common.gdshaderinc"

void fragment() {
	float tip = smoothstep(tip_position, tip_position + tip_falloff, vfx_tc0.y);

	ALBEDO = wick_color.rgb * (1.0 - clamp(specular, 0.0, 1.0));
	METALLIC = 0.0;
	SPECULAR = min(sqrt(max(specular, 0.0) / 0.16), 1.0);
	ROUGHNESS = vfx_urp_roughness(smoothness);
	EMISSION = (tip_color.rgb * clamp(tip, 0.0, 1.0)) * emissive_intensity;
}
