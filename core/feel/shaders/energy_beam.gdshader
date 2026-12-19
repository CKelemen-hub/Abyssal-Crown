// Beam core: white-hot down the middle, coloured at the edges, with energy
// streaks racing toward the tip. Drawn on a tube whose UV.y runs from the
// muzzle (0) to the tip (1). Additive.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 core_color : source_color = vec4(0.92, 0.98, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(0.36, 0.9, 1.0, 1.0);
uniform float energy = 3.0;
uniform float scroll = 6.0;
uniform float fade = 1.0;
// How far the beam has reached (0..1 of its length).
uniform float reach = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	if (UV.y > reach) {
		discard;
	}
	float facing = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float centre = pow(facing, 1.5);
	float n = noise(vec2(UV.x * 8.0, UV.y * 30.0 - TIME * scroll * 4.0));
	float streak = smoothstep(0.45, 0.9, n);
	float flicker = 0.9 + 0.1 * sin(TIME * 60.0 + UV.y * 20.0);
	// Brighter right at the muzzle, softer near the tip.
	float along = mix(1.2, 0.85, UV.y) * (1.0 - smoothstep(reach - 0.03, reach, UV.y) * 0.5);
	vec3 col = mix(edge_color.rgb, core_color.rgb, centre) * (0.7 + 0.6 * streak);
	float strength = (0.35 + 0.65 * centre + streak * 0.3) * along * flicker;
	ALBEDO = col * energy * strength * fade;
	ALPHA = 1.0;
}
