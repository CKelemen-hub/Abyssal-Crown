// Strata below the archive. Two sheets drift at different speeds and heights.
shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never;

uniform float stratum = 0.0;
uniform vec3 deep : source_color = vec3(0.036, 0.103, 0.14);
uniform vec3 luminous : source_color = vec3(0.16, 0.63, 0.64);
varying vec2 location;

void vertex() {
	location = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 t = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash(i), hash(i + vec2(1,0)), t.x),
		mix(hash(i + vec2(0,1)), hash(i + vec2(1,1)), t.x), t.y);
}

void fragment() {
	vec2 p = location * vec2(0.14, 0.083) + vec2(11.2, 5.4) * stratum;
	p += TIME * vec2(0.018 - 0.031 * stratum, 0.032);
	float eddy = cloud(p - vec2(0.0, TIME * 0.052));
	p.x += eddy * 1.6;
	float body = cloud(p * 1.8) * 0.56 + eddy * 0.32 + cloud(p * 5.7) * 0.12;
	float wisp = smoothstep(0.25, 0.86, body);
	ALBEDO = mix(deep, luminous, wisp * wisp);
	ALPHA = mix(0.76, wisp * 0.5, stratum);
}
