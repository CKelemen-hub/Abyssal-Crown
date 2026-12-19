// Spinning spiral of wind on the floor: curved arms that wind in toward the
// centre, brightest at mid radius. Additive, drawn on a flat quad (UV 0..1).
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 color : source_color = vec4(0.0, 0.8, 0.9, 1.0);
uniform vec4 core_color : source_color = vec4(0.88, 0.89, 0.93, 1.0);
uniform float energy = 1.0;
uniform float arms = 5.0;
// How tightly the arms wind (turns from rim to centre).
uniform float twist = 2.2;
uniform float spin_speed = 4.0;
uniform float fade = 1.0;
// Rim ring strength (0 = none).
uniform float rim = 0.6;
uniform float seed = 0.0;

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
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	float a = atan(p.y, p.x) / 6.28318;
	float spiral = a * arms + (1.0 - r) * twist * arms * 0.3 + TIME * spin_speed * 0.16 + seed;
	float arm = pow(0.5 + 0.5 * sin(spiral * 6.28318), 6.0);
	float n = noise(vec2(a * 24.0 + seed * 5.0, r * 6.0 - TIME * 2.0));
	float radial = smoothstep(0.05, 0.35, r) * (1.0 - smoothstep(0.75, 1.0, r));
	float aa = fwidth(r) * 1.5;
	float ring = (1.0 - smoothstep(0.012 - aa, 0.012 + aa, abs(r - 0.96))) * rim;
	float strength = (arm * (0.25 + 0.75 * n) * radial + ring) * fade;
	vec3 col = color.rgb * energy * strength + core_color.rgb * energy * pow(arm, 4.0) * radial * 0.6 * fade;
	ALBEDO = col;
	ALPHA = 1.0;
}
