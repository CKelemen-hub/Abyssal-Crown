shader_type spatial;

// Anchor the fracture network across adjoining slabs and imported icefalls.
uniform sampler2D cracks : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D frost : hint_normal, repeat_enable, filter_linear_mipmap;
// World XZ and radius in metres. A zero radius disables subsurface detail.
uniform vec3 detail_region = vec3(-52.0, 12.0, 15.0);
varying vec3 p;
varying vec3 face;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face = MODEL_NORMAL_MATRIX * NORMAL;
}

// Sparse pockets of trapped air. Fade the smallest bubbles before they alias.
float air_pockets(vec2 plane, float footprint) {
	vec2 cell = floor(plane);
	vec3 h = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	h += dot(h, h.yzx + 33.33);
	vec3 random = fract((h.xxy + h.yzz) * h.zyx);
	vec2 offset = fract(plane) - (0.22 + 0.56 * random.xy);
	float radius = 0.055 + 0.092 * random.z;
	float aa = max(0.005, footprint * 0.5);
	float bubble = 1.0 - smoothstep(radius - aa, radius + aa, length(offset));
	return bubble * smoothstep(0.56, 0.84, random.z) * (1.0 - smoothstep(0.14, 0.43, footprint));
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

	// Evaluate derivatives before branching so adjacent pixels share valid mip levels.
	float region = 1.0 - smoothstep(0.74, 1.0, distance(p.xz, detail_region.xy) / max(0.001, detail_region.z));
	vec2 plane = vec2(cut.y + cut.x * 0.36, cut.x - cut.y * 0.29);
	vec2 dx = dFdx(plane);
	vec2 dy = dFdy(plane);
	if (region > 0.0 && detail_region.z > 0.0) {
		// A second fracture layer offset along the refracted view ray gives
		// shallow parallax without transparency or a screen texture.
		vec3 eye = mat3(INV_VIEW_MATRIX) * VIEW;
		vec3 ray = refract(-eye, n, 0.763);
		vec2 inner = plane + vec2(ray.y - ray.z * 0.3, ray.x + ray.z * 0.7) * 0.24;
		float fracture = textureGrad(cracks, inner * 0.31, dx * 0.31, dy * 0.31).g;
		float seam = smoothstep(0.095, 0.31, fracture);
		float air = air_pockets(inner * 5.5, max(length(dx), length(dy)) * 5.5);
		float clear = region * (1.0 - rime) * (1.0 - 0.7 * fissure);
		float scatter = clear * (0.32 * seam + 0.58 * air);
		ALBEDO = mix(ALBEDO, vec3(0.43, 0.69, 0.76), scatter);
		// Cold skylight penetrates the thin upper edges, muted by opaque frost.
		float edge = 1.0 - clamp(dot(n, eye), 0.0, 1.0);
		float sky = smoothstep(-0.55, 0.55, n.y);
		float transmission = clear * sky * (0.12 + depth) * (0.20 + edge * edge);
		EMISSION += vec3(0.043, 0.19, 0.25) * (transmission + 0.55 * scatter);
	}
}
