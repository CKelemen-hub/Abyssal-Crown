// Shockwave cone: crisp rings racing from the apex (UV.y = 0) to the mouth
// (UV.y = 1), a bright rim at the mouth and a faint glowing skin. Additive.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 color : source_color = vec4(0.36, 0.9, 1.0, 1.0);
uniform vec4 core_color : source_color = vec4(0.88, 0.95, 1.0, 1.0);
uniform float energy = 1.8;
// 0..1: how far the rings have travelled.
uniform float progress = 0.0;
uniform float fade = 1.0;

void fragment() {
	float y = UV.y;
	float aa = fwidth(y) * 1.5;
	float facing = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float sil = pow(1.0 - facing, 2.0);
	float rings = 0.0;
	for (int i = 0; i < 3; i++) {
		float pos = progress * 1.3 - float(i) * 0.22;
		float w = 0.02 + 0.012 * float(i);
		rings += (1.0 - smoothstep(w - aa, w + aa, abs(y - pos))) * step(0.0, pos) * (1.0 - float(i) * 0.3);
	}
	float mouth = (1.0 - smoothstep(0.03 - aa, 0.03 + aa, abs(y - 0.97))) * smoothstep(0.3, 0.6, progress);
	float skin = 0.025 + sil * 0.35;
	float body = skin * smoothstep(0.0, 0.3, y) * step(y, progress * 1.3);
	vec3 col = color.rgb * energy * (body + rings + mouth * 0.8) + core_color.rgb * energy * (rings * 0.3 + mouth * 0.4);
	ALBEDO = col * fade;
	ALPHA = 1.0;
}
