// Translucent wind: streaks of light stretched along UV.x that scroll, with a
// brighter core colour on the strongest streaks. Additive, so it reads as air
// lit from inside. Ribbons use UV.x along and UV.y across; tubes, funnels and
// domes use UV.x around and UV.y up.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 color : source_color = vec4(0.0, 0.8, 0.9, 1.0);
uniform vec4 core_color : source_color = vec4(0.88, 0.89, 0.93, 1.0);
uniform float energy = 1.6;
uniform float core_energy = 2.0;
// Streaks scroll along UV.x at this speed (UV units per second).
uniform float scroll = 1.5;
// Shifts the streaks with height, so they spiral on tubes.
uniform float slant = 0.0;
// How many streak rows fit across UV.y, and their length along UV.x.
uniform float rows = 7.0;
uniform float streak_length = 2.0;
// Soft fade at UV.y = 0 and UV.y = 1.
uniform float fade_low = 0.3;
uniform float fade_high = 0.3;
// 0 = constant, 1 = pointed at both ends of UV.x (ribbons).
uniform float taper = 0.0;
// Ribbons: how far the head has travelled along UV.x (0..1).
uniform float reveal = 1.0;
// Glows the silhouette of round shapes.
uniform float fresnel = 0.0;
// Overall strength 0..1 (fades the effect in and out).
uniform float fade = 1.0;
// How much of the surface is empty between streaks (0 = solid sheet).
uniform float gaps = 0.45;
uniform float seed = 0.0;
uniform float time_offset = 0.0;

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
	float x = UV.x;
	float y = UV.y;
	if (x > reveal) {
		discard;
	}
	float t = TIME + time_offset;
	float xs = clamp(x / max(reveal, 0.001), 0.0, 1.0);
	float tip = mix(1.0, pow(max(sin(3.14159 * xs), 0.0), 0.7), taper);
	// Ribbon width shrinks toward the tips around the centre line.
	float yc = abs(y - 0.5) * 2.0;
	if (taper > 0.0 && yc > tip) {
		discard;
	}
	float yy = taper > 0.0 ? (yc / max(tip, 0.001)) * 0.5 + 0.5 : y;

	vec2 sp = vec2((x + y * slant) * streak_length - t * scroll, y * rows) + seed * 11.0;
	float n = noise(sp) * 0.65 + noise(sp * vec2(2.0, 2.7) + 4.0) * 0.35;
	float streak = smoothstep(gaps, gaps + 0.35, n);
	float core = smoothstep(0.78, 0.95, n);

	float edge_fade = smoothstep(0.0, fade_low, yy) * (1.0 - smoothstep(1.0 - fade_high, 1.0, yy));
	if (taper > 0.0) {
		edge_fade = 1.0 - smoothstep(0.55, 1.0, yy);
		// Leading part of a ribbon is brighter than its tail.
		edge_fade *= mix(0.45, 1.0, xs);
	}
	float rim = 0.0;
	if (fresnel > 0.0) {
		rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0) * fresnel;
	}
	float a = (streak * 0.8 + rim + 0.12 * (1.0 - gaps)) * edge_fade * fade;
	vec3 col = color.rgb * energy * a + core_color.rgb * core_energy * core * edge_fade * fade;
	ALBEDO = col;
	ALPHA = 1.0;
}
