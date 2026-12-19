// Floor mark: a jagged, many-pointed sigil with a glowing outline, a dark
// see-through fill and a broken inner ring. Drawn on a flat quad (UV 0..1).
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 fill_color : source_color = vec4(0.05, 0.03, 0.12, 0.6);
uniform vec4 edge_color : source_color = vec4(0.31, 0.86, 0.78, 1.0);
uniform float edge_energy = 3.0;
// Optional second colour inside the outline (alpha = how much).
uniform vec4 inner_color : source_color = vec4(0.0, 0.0, 0.0, 0.0);
uniform float spikes = 7.0;
uniform float line_width = 0.035;
// 0..1, multiplies the glow (the script drives it for the pulse).
uniform float pulse = 0.0;
uniform float fade = 1.0;
uniform float seed = 0.0;

float hash1(float n) {
	return fract(sin(n * 91.345 + seed * 13.1) * 47453.5453);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) / 6.28318 + 0.5;
	float k = a * spikes;
	float id = floor(k);
	float f = fract(k);
	// Each spike gets its own length and a slight hook, so it reads as drawn.
	float len = 0.78 + hash1(id) * 0.2;
	float hook = (hash1(id + 7.0) - 0.5) * 0.25;
	float t = abs(f - 0.5 + hook * (1.0 - r)) * 2.0;
	float star_r = mix(len, 0.42, pow(clamp(t, 0.0, 1.0), 0.55));
	float d = r - star_r;
	float aa = fwidth(d) * 1.2;
	float outline = 1.0 - smoothstep(line_width - aa, line_width + aa, abs(d));
	float inside = 1.0 - smoothstep(-aa, aa, d);

	// Broken inner ring: three arcs.
	float ring_d = abs(r - 0.3);
	float gaps = step(0.12, fract(a * 3.0 + seed));
	float ring = (1.0 - smoothstep(line_width * 0.8 - aa, line_width * 0.8 + aa, ring_d)) * gaps;

	float glow_amount = max(outline, ring);
	float energy = edge_energy * (0.75 + 0.5 * pulse);
	vec3 fill = mix(fill_color.rgb, inner_color.rgb * 1.5, inner_color.a * smoothstep(0.3, 0.75, r));
	vec3 col = mix(fill, edge_color.rgb * energy, glow_amount);
	float alpha = max(inside * fill_color.a * smoothstep(0.25, 0.4, r), glow_amount);
	// Soft halo just outside the outline.
	float halo = (1.0 - smoothstep(0.0, 0.12, d)) * step(0.0, d) * 0.35 * (0.6 + 0.4 * pulse);
	col = mix(col, edge_color.rgb * energy * 0.6, halo * (1.0 - glow_amount));
	alpha = max(alpha, halo);
	ALBEDO = col;
	ALPHA = clamp(alpha * fade, 0.0, 1.0);
}
