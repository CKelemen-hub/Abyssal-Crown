// Toon look for the room's props (stone, bark, leaves, blossom, clouds): the
// same banded light as the characters (core/feel/shaders/toon.gdshader), plus
// painterly colour blotches and moss on upward faces, so plain grey-box shapes
// read as hand-painted stone. The vertex colour tints each merged part.
shader_type spatial;

uniform vec4 albedo : source_color = vec4(1.0);
uniform vec4 moss_color : source_color = vec4(0.17, 0.31, 0.22, 1.0);
uniform float moss_amount : hint_range(0.0, 1.0) = 0.0;
uniform float blotch_strength : hint_range(0.0, 1.0) = 0.25;
uniform float blotch_scale = 0.9;
uniform vec4 rim_color : source_color = vec4(0.45, 0.8, 0.8, 1.0);
uniform float rim_strength : hint_range(0.0, 4.0) = 0.2;
uniform float rim_width : hint_range(0.0, 1.0) = 0.3;
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy : hint_range(0.0, 16.0) = 0.0;
// Brightness of the dark band compared with the lit band.
uniform float shadow_band : hint_range(0.0, 1.0) = 0.45;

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

float fbm(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += a * noise(p);
		p *= 2.07;
		a *= 0.5;
	}
	return v / 0.875;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float n = fbm(world_pos * blotch_scale);
	vec3 col = albedo.rgb * COLOR.rgb * (1.0 + (n - 0.5) * 2.0 * blotch_strength);
	if (moss_amount > 0.0) {
		float up = smoothstep(0.2, 0.75, world_normal.y);
		float patch = fbm(world_pos * 1.9 + vec3(4.1, 0.0, 2.7));
		float moss = up * smoothstep(1.0 - moss_amount, 1.12 - moss_amount, patch * 0.8 + up * 0.35);
		col = mix(col, moss_color.rgb * (0.8 + 0.4 * n), moss);
	}
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = smoothstep(1.0 - rim_width, 1.0 - rim_width + 0.12, 1.0 - facing);
	EMISSION = emission_color.rgb * emission_energy + rim_color.rgb * rim * rim_strength;
}

void light() {
	float lit = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	float bands = mix(0.0, shadow_band, smoothstep(0.02, 0.06, lit));
	bands = mix(bands, 1.0, smoothstep(0.42, 0.48, lit));
	DIFFUSE_LIGHT += LIGHT_COLOR * bands;
}
