// Cel-shaded look shared by every character and enemy: light falls off in a few
// flat bands instead of a smooth gradient, and a coloured rim lights the edges.
shader_type spatial;

uniform vec4 albedo : source_color = vec4(0.5, 0.5, 0.55, 1.0);
uniform vec4 rim_color : source_color = vec4(0.1, 0.8, 0.7, 1.0);
uniform float rim_strength : hint_range(0.0, 4.0) = 0.8;
// How far the rim reaches in from the edge (0 = none, 1 = whole surface).
uniform float rim_width : hint_range(0.0, 1.0) = 0.35;
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy : hint_range(0.0, 16.0) = 0.0;
// Brightness of the dark band compared with the lit band.
uniform float shadow_band : hint_range(0.0, 1.0) = 0.45;

void fragment() {
	ALBEDO = albedo.rgb;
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
