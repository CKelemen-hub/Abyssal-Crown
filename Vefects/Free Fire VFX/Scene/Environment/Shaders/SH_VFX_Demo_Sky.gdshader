// Vefects - sky of the Unity "Asset VFX URP" demo scene.
// Unity draws the Skybox/Procedural material M_Sky (sun = the scene's Directional Light) as the background, while a
// Reflection Probe with a custom HDRI (T_VFX_Lush_HDRI_01_R_225, intensity multiplier 1.333, box 10000 m: the
// whole scene) gives the reflections. Godot has one sky for both, so this shader draws the procedural sky (exported
// from Unity as a panorama) and, when Godot renders the radiance cubemap used for reflections, the HDRI (exported
// from Unity's cubemap, same orientation) times the probe intensity. Ambient light is the scene's flat color (set in
// the Environment), as in Unity (Environment Lighting: Color).
shader_type sky;

uniform sampler2D background : filter_linear, repeat_enable, hint_default_black;
uniform sampler2D reflection : filter_linear, repeat_enable, hint_default_black;
uniform float reflection_intensity = 1.333;

void sky() {
	if (AT_CUBEMAP_PASS) {
		COLOR = texture(reflection, SKY_COORDS).rgb * reflection_intensity;
	} else {
		COLOR = texture(background, SKY_COORDS).rgb;
	}
}
