shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float phase = 0.0;
varying vec3 bind;

void vertex() {
	bind = VERTEX;
	float tail = 1.0 - smoothstep(0.2, 3.25, bind.y);
	VERTEX.xz *= 1.0 + tail * 0.075 * sin(phase * 6.0 + bind.y * 3.0);
	VERTEX.y += 0.09 * sin(phase * 4.0 + bind.x * 1.2 + bind.z * 0.7);
}

void fragment() {
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 2.4);
	float pulse = pow(max(0.0, cos(4.6 * bind.y - phase * 6.0 + bind.z)), 8.0);
	vec3 tint = COLOR.rgb;
	ALBEDO = tint * (0.78 + pulse * 0.29);
	EMISSION = (tint * tint * (1.5 + pulse) + rim * vec3(0.03,0.54,0.73)) * (0.3 + tint.g);
}
