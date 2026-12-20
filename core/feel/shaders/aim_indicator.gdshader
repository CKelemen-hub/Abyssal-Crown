shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Translucent cyan-blue comic-style ability aiming & 2s charge indicator.
// mode = 0: Line/Beam skillshot (double glowing cyan rails, comic halftone fill,
//           forward charge-fill sweep & chevrons — NO outer range circle).
// mode = 1: AoE Rune Circle (double arcane ring, 4-way ticks, directional
//           pointer, radial charge-fill expansion — NO outer range circle).

uniform int mode = 0;
uniform vec4 color : source_color = vec4(0.365, 0.902, 1.0, 1.0);
uniform vec4 core_color : source_color = vec4(0.88, 0.98, 1.0, 1.0);
uniform vec4 ink_color : source_color = vec4(0.04, 0.10, 0.22, 1.0);
uniform float charge : hint_range(0.0, 1.0) = 0.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float aspect = 5.0; // length / width for line mode

void fragment() {
	float pulse = 0.88 + 0.12 * sin(TIME * (5.0 + charge * 14.0));
	vec3 col = color.rgb;
	float alpha = 0.0;

	if (mode == 0) {
		// UV.x = 0..1 across beam width; UV.y = 0 (muzzle) -> 1 (tip).
		float edge_x = abs(UV.x - 0.5) * 2.0; // 0 center .. 1 rail
		float along = UV.y;

		// Soft tip & base fade so there's no harsh box cut at the very ends.
		float tip_fade = 1.0 - smoothstep(0.92, 1.0, along);
		float base_fade = smoothstep(0.0, 0.05, along);
		float end_mask = tip_fade * base_fade;

		// Subtle comic halftone dot pattern inside the translucent body.
		vec2 dot_uv = fract(vec2(UV.x * 8.0, along * aspect * 4.0)) - 0.5;
		float halftone = 1.0 - smoothstep(0.18, 0.26, length(dot_uv));

		// Crisp cyan glowing side rails + dark comic ink inner edge.
		float rail = smoothstep(0.84, 0.93, edge_x) * (1.0 - smoothstep(0.96, 1.0, edge_x));
		float ink_line = smoothstep(0.77, 0.84, edge_x) * (1.0 - smoothstep(0.84, 0.88, edge_x));

		// Subtle forward-marching comic chevrons along the centerline.
		float chev_coord = fract(along * aspect * 0.75 - TIME * (1.4 + charge * 2.5) + edge_x * 0.42);
		float chev = smoothstep(0.82, 0.91, chev_coord) * (1.0 - smoothstep(0.94, 1.0, chev_coord))
			* (1.0 - smoothstep(0.55, 0.82, edge_x));

		// Live charge-fill bar sweeping from muzzle (0) -> tip (1).
		float fill_edge = clamp(charge, 0.0, 1.0);
		float charged_area = 1.0 - smoothstep(fill_edge - 0.03, fill_edge + 0.01, along);
		float charge_front = smoothstep(fill_edge - 0.035, fill_edge, along)
			* (1.0 - smoothstep(fill_edge, fill_edge + 0.025, along))
			* step(0.01, charge);

		float body_alpha = (0.11 + 0.06 * halftone) + charged_area * (0.14 + 0.08 * halftone);
		float line_alpha = rail * (0.85 + 0.15 * charge) + chev * (0.32 + 0.35 * charge) + charge_front * 0.92;

		col = mix(color.rgb, ink_color.rgb, ink_line * 0.65);
		col = mix(col, core_color.rgb * (1.65 + charge * 0.8), clamp(rail * 0.75 + charge_front + chev * 0.5, 0.0, 1.0));
		alpha = clamp((body_alpha + line_alpha + ink_line * 0.45) * end_mask * pulse * fade, 0.0, 0.92);
	} else {
		// Mode 1: Translucent cyan arcane AoE rune circle (centered at UV 0.5, 0.5).
		vec2 p = (UV - 0.5) * 2.0;
		float r = length(p);
		if (r > 1.0) {
			discard;
		}
		float ang = atan(p.y, p.x);

		// Comic halftone fill inside circle.
		vec2 dot_uv = fract(UV * 18.0) - 0.5;
		float halftone = 1.0 - smoothstep(0.18, 0.28, length(dot_uv));

		// Double outer cyan rune rings + dark comic ink hairline.
		float outer_ring = smoothstep(0.92, 0.96, r) * (1.0 - smoothstep(0.975, 1.0, r));
		float inner_ring = smoothstep(0.80, 0.83, r) * (1.0 - smoothstep(0.85, 0.88, r));
		float ink_ring = smoothstep(0.88, 0.92, r) * (1.0 - smoothstep(0.92, 0.94, r));

		// Rotating stylized rune ticks between outer and inner rings.
		float tick_wave = abs(sin((ang + TIME * 0.45) * 8.0));
		float rune_ticks = smoothstep(0.82, 0.94, tick_wave)
			* smoothstep(0.83, 0.86, r) * (1.0 - smoothstep(0.91, 0.93, r));

		// 4-way crisp crosshair lines (like Reference Image 2).
		float cross_x = 1.0 - smoothstep(0.008, 0.018, abs(p.x));
		float cross_y = 1.0 - smoothstep(0.008, 0.018, abs(p.y));
		float crosshair = max(cross_x, cross_y) * smoothstep(0.12, 0.16, r) * (1.0 - smoothstep(0.82, 0.86, r)) * 0.45;

		// Center bullseye dot.
		float center_ring = smoothstep(0.06, 0.085, r) * (1.0 - smoothstep(0.10, 0.125, r));

		// Live radial charge expansion from center (0) -> rim (1).
		float charged_area = 1.0 - smoothstep(charge - 0.04, charge + 0.01, r);
		float charge_ring = smoothstep(charge - 0.04, charge, r)
			* (1.0 - smoothstep(charge, charge + 0.03, r))
			* step(0.02, charge);

		float body_alpha = (0.10 + 0.05 * halftone) + charged_area * (0.14 + 0.07 * halftone);
		float detail_alpha = outer_ring * 0.92 + inner_ring * 0.65 + rune_ticks * 0.72 + crosshair + center_ring * 0.75 + charge_ring * 0.95;

		col = mix(color.rgb, ink_color.rgb, ink_ring * 0.6);
		col = mix(col, core_color.rgb * (1.55 + charge * 0.85), clamp(outer_ring * 0.75 + charge_ring + rune_ticks * 0.5, 0.0, 1.0));
		alpha = clamp((body_alpha + detail_alpha + ink_ring * 0.4) * pulse * fade, 0.0, 0.92);
	}

	if (alpha < 0.02) {
		discard;
	}
	ALBEDO = col;
	ALPHA = alpha;
}
