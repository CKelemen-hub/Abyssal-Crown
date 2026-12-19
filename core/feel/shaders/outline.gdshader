// Ink outline drawn as a slightly bigger, inside-out copy of the mesh
// ("inverted hull"). Deep blue-black ink, not pure black, like a painted illustration.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

uniform vec4 outline_color : source_color = vec4(0.035, 0.043, 0.063, 1.0);
uniform float thickness = 0.03;

void vertex() {
	VERTEX += NORMAL * thickness;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
