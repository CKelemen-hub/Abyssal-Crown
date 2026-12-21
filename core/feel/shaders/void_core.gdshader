shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always;

// True opaque pitch-black 3D Black Hole Event Horizon sphere.
// Pure abyssal void in the center (zero see-through bleed) ringed by a razor-thin
// blazing gravitational-lensing photon edge with subtle animated plasma shimmer.

uniform vec4 core_color : source_color = vec4(0.004, 0.001, 0.012, 1.0);
uniform vec4 rim_color : source_color = vec4(0.68, 0.16, 1.0, 1.0);
uniform vec4 hot_rim_color : source_color = vec4(1.0, 0.86, 1.0, 1.0);
uniform float rim_power : hint_range(2.0, 10.0) = 5.2;
uniform float rim_strength : hint_range(1.0, 8.0) = 4.5;

void fragment() {
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, rim_power);
	float shimmer = 0.86 + 0.14 * sin(TIME * 7.0 + UV.x * 25.13 + UV.y * 12.56);
	float f = fresnel * shimmer;

	// Pitch-black singularity interior, snapping to electric violet -> white-hot photon ring at the very edge
	float violet_band = smoothstep(0.24, 0.36, f);
	float hot_band = smoothstep(0.58, 0.72, f);

	vec3 col = core_color.rgb;
	col = mix(col, rim_color.rgb * rim_strength, violet_band);
	col = mix(col, hot_rim_color.rgb * (rim_strength * 1.35), hot_band);

	ALBEDO = col;
}
