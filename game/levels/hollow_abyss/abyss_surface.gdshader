shader_type spatial;
// Painterly world-space triplanar toon-lit dungeon surface shader for Hollow Abyss.
// Tiles textures cleanly at world scale (no UV stretch on slabs, bridges, arches, walls)
// with stepped cel shading and cool teal-cyan rim light.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float world_tile = 4.5;
uniform bool use_uv = false;
uniform vec4 rim_color : source_color = vec4(0.18, 0.92, 0.84, 1.0);
uniform float rim_strength = 0.22;
uniform float shadow_floor = 0.36;

varying vec3 v_world_pos;
varying vec3 v_world_norm;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 tex_col;
	if (use_uv) {
		tex_col = texture(albedo_tex, UV).rgb;
	} else {
		vec3 w = abs(v_world_norm);
		w = pow(w, vec3(6.0));
		w /= max(w.x + w.y + w.z, 0.001);
		vec3 cx = texture(albedo_tex, v_world_pos.zy / world_tile).rgb;
		vec3 cy = texture(albedo_tex, v_world_pos.xz / world_tile).rgb;
		vec3 cz = texture(albedo_tex, v_world_pos.xy / world_tile).rgb;
		tex_col = cx * w.x + cy * w.y + cz * w.z;
	}
	ALBEDO = tex_col * tint.rgb;
	ROUGHNESS = 0.88;
	METALLIC = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float band = smoothstep(-0.08, 0.14, ndl);
	float shade = mix(shadow_floor, 1.0, band);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * ATTENUATION * shade;

	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	SPECULAR_LIGHT += rim_color.rgb * fresnel * rim_strength * ATTENUATION;
}
