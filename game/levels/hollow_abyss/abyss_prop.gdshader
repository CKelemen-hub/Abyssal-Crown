// Look for the Hollow Abyss prop stand-ins (simple shapes merged into one mesh,
// tinted per part by vertex colour): banded cel light like the characters,
// painterly colour blotches, and the art board's dual rim light (cyan from one
// side, violet from the other) as emission so silhouettes read in deep shadow.
shader_type spatial;

uniform vec4 albedo : source_color = vec4(1.0);
uniform float blotch_strength : hint_range(0.0, 1.0) = 0.22;
uniform float blotch_scale = 1.3;
uniform vec4 rim_color : source_color = vec4(0.17, 0.99, 0.98, 1.0);
uniform vec4 rim_color_b : source_color = vec4(0.72, 0.33, 0.97, 1.0);
uniform vec3 rim_dir = vec3(-1.0, 0.35, 0.0);
uniform float rim_strength : hint_range(0.0, 4.0) = 0.35;
uniform float rim_width : hint_range(0.0, 1.0) = 0.32;
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy : hint_range(0.0, 16.0) = 0.0;
uniform float shadow_band : hint_range(0.0, 1.0) = 0.4;
uniform float detail_strength : hint_range(0.0, 1.0) = 0.16;
uniform float detail_scale = 5.5;
uniform float roughness_base : hint_range(0.0, 1.0) = 0.78;
uniform float specular_strength : hint_range(0.0, 1.0) = 0.22;

varying vec3 world_pos;
varying vec3 world_normal;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x),
			mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x),
			mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float n = noise(world_pos * blotch_scale) * 0.65 + noise(world_pos * blotch_scale * 2.3) * 0.35;
	// Vertex colours are written in sRGB; light works in linear.
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = albedo.rgb * base * (1.0 + (n - 0.5) * 2.0 * blotch_strength);
	ROUGHNESS = clamp(roughness_base + (n - 0.5) * 0.24, 0.25, 0.98);
	SPECULAR = specular_strength;

	vec3 n_geom = normalize(world_normal);
	if (detail_strength > 0.001) {
		float eps = 0.04;
		vec3 dp = world_pos * detail_scale;
		float h0 = noise(dp);
		vec3 grad = vec3(
			noise(dp + vec3(eps, 0.0, 0.0)) - h0,
			noise(dp + vec3(0.0, eps, 0.0)) - h0,
			noise(dp + vec3(0.0, 0.0, eps)) - h0
		) / eps;
		vec3 surf_grad = grad - n_geom * dot(grad, n_geom);
		vec3 perturbed = normalize(n_geom - surf_grad * detail_strength);
		NORMAL = normalize(mat3(VIEW_MATRIX) * perturbed);
	}

	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = smoothstep(1.0 - rim_width, 1.0 - rim_width + 0.12, 1.0 - facing);
	float side = smoothstep(-0.25, 0.25, dot(n_geom, normalize(rim_dir)));
	vec3 rim_col = mix(rim_color_b.rgb, rim_color.rgb, side);
	EMISSION = emission_color.rgb * emission_energy + rim_col * rim * rim_strength;
}

void light() {
	float lit = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	float bands = mix(0.0, shadow_band, smoothstep(0.02, 0.06, lit));
	bands = mix(bands, 1.0, smoothstep(0.42, 0.48, lit));
	DIFFUSE_LIGHT += LIGHT_COLOR * bands;

	vec3 half_vec = normalize(LIGHT + VIEW);
	float ndh = max(dot(NORMAL, half_vec), 0.0);
	float spec_power = mix(48.0, 8.0, ROUGHNESS);
	float spec = pow(ndh, spec_power) * (1.0 - ROUGHNESS) * SPECULAR_AMOUNT;
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * smoothstep(0.12, 0.32, spec) * 0.35 * max(bands, 0.1);
}
