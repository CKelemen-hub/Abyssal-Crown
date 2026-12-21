shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// Stylized animated billboarded brazier flame (warm amber fire or cold cyan fire).
// Pure additive teardrop with flickering flame tongues — zero flat card edges.

uniform vec4 outer_color : source_color = vec4(1.0, 0.45, 0.08, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.94, 0.72, 1.0);
uniform float energy = 2.6;
uniform float seed = 0.0;

void vertex() {
	// Y-axis cylindrical billboard facing camera cleanly from isometric view
	vec3 cam_right = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 up = vec3(0.0, 1.0, 0.0);
	vec3 fwd = normalize(cross(cam_right, up));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(cam_right, 0.0),
		vec4(up, 0.0),
		vec4(fwd, 0.0),
		MODEL_MATRIX[3]
	);
}

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x),
		mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void fragment() {
	// UV.y = 0 at top of QuadMesh, 1 at bottom -> flip so h = 0 at base, 1 at tip
	float h = 1.0 - UV.y;
	float x = (UV.x - 0.5) * 2.0;
	float t = TIME * 3.8 + seed * 7.3;

	// Rising turbulent flame sway
	float n1 = noise2(vec2(x * 2.2 + seed, h * 3.8 - t));
	float n2 = noise2(vec2(x * 4.5 - seed, h * 7.2 - t * 1.6));
	float sway = (n1 - 0.5) * 0.48 * h;

	// Teardrop width narrows toward the tip
	float width = mix(0.68, 0.04, pow(h, 0.78));
	float dist = abs(x + sway) / max(width, 0.02);
	float body = smoothstep(1.12, 0.15, dist) * smoothstep(0.0, 0.14, h) * smoothstep(1.0, 0.28, h);
	float tongues = smoothstep(0.28, 0.85, n1 * 0.65 + n2 * 0.35 + (1.0 - h) * 0.45);
	float shape = body * tongues;

	if (shape < 0.02) {
		discard;
	}

	float core = smoothstep(0.55, 0.08, dist) * smoothstep(0.68, 0.08, h);
	vec3 col = mix(outer_color.rgb, core_color.rgb, clamp(core * 1.15, 0.0, 1.0)) * energy;
	ALBEDO = col * shape;
	ALPHA = clamp(shape, 0.0, 1.0);
}
