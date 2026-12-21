shader_type spatial;

varying vec3 local;
varying vec3 xyz;

void vertex() {
	local = VERTEX;
	xyz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (dot(n, VIEW) < 0.0) n = -n;
	NORMAL = n;
	float edge = pow(1.0 - max(dot(n, VIEW), 0.0), 2.4);
	float band = local.y * 8.0 + local.x * 4.0 + sin(local.z * 6.5) + sin(local.y * 5.3);
	float seam = pow(0.5 + 0.5 * sin(band), 24.0);
	float facet = clamp(dot(n, normalize(vec3(-0.76,0.34,0.5))) * 0.54 + 0.42, 0.0, 1.0);
	float glow = smoothstep(-0.2, 3.5, xyz.y) * (0.28 + 0.72 * facet);
	vec3 deep = vec3(0.002, 0.042, 0.085);
	vec3 frost = vec3(0.09, 0.82, 0.91);
	ALBEDO = mix(deep, frost, glow);
	EMISSION = vec3(0.01, 0.58, 0.78) * (0.13 + glow + 0.09 * seam) + frost * edge * 0.85;
	ROUGHNESS = 0.24;
	SPECULAR = 0.65;
}
