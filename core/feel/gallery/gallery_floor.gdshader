// Gallery floor: dark stone slabs, one metre each, so effect sizes can be
// judged against the grid. Lit normally.
shader_type spatial;

uniform vec4 stone : source_color = vec4(0.11, 0.15, 0.17, 1.0);
uniform vec4 grout : source_color = vec4(0.05, 0.07, 0.08, 1.0);

varying vec3 world_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 cell = floor(world_pos.xz);
	vec2 f = fract(world_pos.xz);
	float edge = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
	float line = 1.0 - smoothstep(0.015, 0.03, edge);
	vec3 c = stone.rgb * (0.85 + 0.3 * hash(cell));
	ALBEDO = mix(c, grout.rgb, line);
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}
