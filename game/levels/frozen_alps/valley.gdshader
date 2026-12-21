shader_type spatial;
render_mode unshaded, fog_disabled;

uniform float layer = 0.0;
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
	vec2 p = vec2(layer * 5.1) + location * vec2(0.062, 0.102) + TIME * vec2(0.019, -0.007);
	float f = cloud(p) * 0.54 + cloud(p * 2.33) * 0.28 + cloud(p * 5.12) * 0.13 + cloud(p * 10.6) * 0.05;
	ALBEDO = mix(vec3(0.058, 0.096, 0.14), vec3(0.36, 0.47, 0.56), f);
	if (layer < 0.5) ALBEDO = vec3(0.19, 0.26, 0.33);
	ALPHA = layer < 0.5 ? 1.0 : smoothstep(0.16, 0.91, f) * (layer < 1.5 ? 0.76 : 0.38);
}
