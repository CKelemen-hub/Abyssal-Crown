shader_type spatial;

// Anchor the fracture network across adjoining slabs and imported icefalls.
uniform sampler2D cracks : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D frost : hint_normal, repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying vec3 face;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec3 n = normalize(face);
	// Crossed projections keep fissures legible on the shelf and its cut sides.
	vec2 cut = vec2(p.x + p.z * 0.57, p.y * 0.76 - p.z * 0.46);
	vec2 shelf = vec2(p.z - p.x * 0.35, p.x + p.y * 0.28);
	float veins = mix(texture(cracks, cut * 0.19).g,
		texture(cracks, shelf * 0.23).g, smoothstep(0.32, 0.87, abs(n.y)));
	vec2 grain = texture(frost, cut * vec2(0.55, 0.14)).xy * 2.0 - 1.0;
	float fissure = smoothstep(0.085, 0.42, veins);
	float rime = smoothstep(0.22, 0.88, n.y + grain.x * 0.32 + veins * 0.65);
	float depth = smoothstep(-0.5, 3.8, p.y + grain.y * 0.55);
	vec3 body = mix(vec3(0.014, 0.044, 0.069), vec3(0.083, 0.225, 0.29), depth);
	vec3 cloudy = mix(body, vec3(0.48, 0.61, 0.66), rime);
	ALBEDO = mix(cloudy, vec3(0.57, 0.71, 0.76), fissure * 0.48);
	ROUGHNESS = mix(0.32 + 0.17 * fissure, 0.84, rime);
	SPECULAR = mix(0.34, 0.18, rime);
	vec3 ripple = vec3(grain.x, grain.y * 0.55, grain.x * 0.57 - grain.y * 0.33);
	NORMAL = mat3(VIEW_MATRIX) * normalize(n + ripple * (0.23 - 0.15 * rime));
	// A trace of scattered light preserves the icefall silhouette in deep shadow.
	EMISSION = cloudy * (0.085 + 0.12 * fissure);
}
