// Translucent energy creature: glowing silhouette edges, a soft inner body and
// rows of scales. UV.x runs along the body (0 = tail, 1 = head), UV.y around
// it. Fins and head parts use UV.y > 1 (no scales). Additive.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 body_color : source_color = vec4(0.0, 0.8, 0.9, 1.0);
uniform vec4 edge_color : source_color = vec4(0.36, 0.9, 1.0, 1.0);
uniform vec4 accent_color : source_color = vec4(0.23, 0.51, 0.96, 1.0);
uniform float energy = 1.6;
uniform float scales = 60.0;
uniform float fade = 1.0;

void fragment() {
	float facing = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float rim = pow(1.0 - facing, 2.0);
	float fin = step(1.0, UV.y);
	// Scallops: offset rows of arcs along the body.
	vec2 s = vec2(UV.x * scales, UV.y * 8.0);
	s.x += step(1.0, mod(floor(s.y), 2.0)) * 0.5;
	vec2 f = fract(s) - vec2(0.5, 0.0);
	float scallop = smoothstep(0.08, 0.0, abs(length(f) - 0.5)) * (1.0 - fin);
	// A blue stripe down the belly side.
	float belly = smoothstep(0.35, 0.5, abs(fract(UV.y) - 0.5)) * (1.0 - fin);
	vec3 col = body_color.rgb * (0.25 + 0.2 * facing);
	col += edge_color.rgb * rim * 1.4;
	col += edge_color.rgb * scallop * 0.35;
	col = mix(col, col + accent_color.rgb * 0.5, belly);
	col += edge_color.rgb * fin * 0.6;
	// The head end glows a little brighter.
	col *= mix(0.6, 1.2, smoothstep(0.0, 0.9, UV.x));
	ALBEDO = col * energy * fade;
	ALPHA = 1.0;
}
