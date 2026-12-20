// Painted luminous energy dragon/spirit: deep ocean-teal core, vibrant turquoise
// body, deep sapphire spine accent, crisp overlapping scale ridges, scrolling
// spirit flow, and bright glowing Fresnel silhouette edges. Alpha-blended so
// coils never wash out to white over additive vortexes.
shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_opaque, shadows_disabled, fog_disabled;

uniform vec4 body_color : source_color = vec4(0.0, 0.78, 0.85, 1.0);
uniform vec4 edge_color : source_color = vec4(0.75, 0.98, 1.0, 1.0);
uniform vec4 accent_color : source_color = vec4(0.14, 0.36, 0.92, 1.0);
uniform float energy = 1.25;
uniform float scales = 42.0;
uniform float fade = 1.0;

void fragment() {
	float facing = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float rim = pow(1.0 - facing, 2.2);
	float fin = step(1.0, UV.y);

	// Overlapping dragon-scale scallops with soft inner shading + bright outer lip.
	vec2 s = vec2(UV.x * scales, UV.y * 9.0);
	s.x += step(1.0, mod(floor(s.y), 2.0)) * 0.5;
	vec2 f = fract(s) - vec2(0.5, 0.0);
	float d = length(f);
	float scallop_line = smoothstep(0.09, 0.01, abs(d - 0.5)) * (1.0 - fin);
	float scallop_shade = smoothstep(0.55, 0.15, d) * (1.0 - fin);

	// Subtle animated spirit energy pulse flowing from head to tail.
	float flow = 0.85 + 0.15 * sin(UV.x * 18.0 - TIME * 7.0);

	// Deep ocean-teal interior -> vibrant turquoise midtones -> electric sapphire back.
	vec3 deep_core = body_color.rgb * vec3(0.06, 0.22, 0.30);
	vec3 mid_teal = body_color.rgb * (0.45 + 0.45 * scallop_shade);
	float spine = smoothstep(0.32, 0.5, abs(fract(UV.y) - 0.5)) * (1.0 - fin);

	vec3 col = mix(deep_core, mid_teal, 0.45 + 0.55 * (1.0 - facing));
	col = mix(col, accent_color.rgb * 0.95, spine * 0.55);
	// Bright cyan-white scale ridges & sharp glowing Fresnel silhouette.
	col += edge_color.rgb * scallop_line * 0.65;
	col += edge_color.rgb * rim * 1.95;
	col += mix(body_color.rgb, edge_color.rgb, 0.65) * fin * 0.75;
	// Head & mane glow slightly hotter than the tail.
	float head_boost = mix(1.22, 0.78, smoothstep(0.0, 0.95, UV.x));

	ALBEDO = col * energy * flow * head_boost;
	ALPHA = clamp((0.76 + rim * 0.24) * fade, 0.0, 1.0);
}
