shader_type spatial;
// Hollow Abyss floors and walls (Stitch R-9 art and texture board): world-space
// triplanar texture so slabs, walls and curved paths tile without stretching,
// stepped cel light, and the board's "rim light against deep shadow": a cyan
// rim on faces turned one way and a violet rim on the other, added as emission
// so it still reads inside deep shadow. An optional rune mask (sampled by UV)
// glows Electric Cyan for rune doors and the arena's rune ring.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float world_tile = 4.5;
uniform bool use_uv = false;
uniform vec4 rim_color : source_color = vec4(0.17, 0.99, 0.98, 1.0);
uniform vec4 rim_color_b : source_color = vec4(0.72, 0.33, 0.97, 1.0);
// World direction the cyan rim comes from; faces turned away get the violet one.
uniform vec3 rim_dir = vec3(-1.0, 0.35, 0.0);
uniform float rim_strength = 0.22;
uniform float shadow_floor = 0.36;

uniform sampler2D rune_mask : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec4 rune_color : source_color = vec4(0.17, 0.99, 0.98, 1.0);
uniform float rune_energy = 0.0;
uniform vec2 rune_uv_scale = vec2(1.0, 1.0);
uniform vec2 rune_uv_offset = vec2(0.0, 0.0);
uniform float rune_pulse = 0.0;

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
	SPECULAR = 0.1;

	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float side = smoothstep(-0.25, 0.25, dot(v_world_norm, normalize(rim_dir)));
	vec3 rim = mix(rim_color_b.rgb, rim_color.rgb, side);
	vec3 glow = rim * fresnel * rim_strength;
	if (rune_energy > 0.0) {
		float m = texture(rune_mask, UV * rune_uv_scale + rune_uv_offset).r;
		float pulse = 1.0 - rune_pulse * 0.35 * (1.0 + sin(TIME * 2.4));
		glow += rune_color.rgb * m * rune_energy * pulse;
	}
	EMISSION = glow;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float band = smoothstep(-0.08, 0.14, ndl);
	float shade = mix(shadow_floor, 1.0, band);
	// Godot applies ALBEDO to DIFFUSE_LIGHT itself afterwards.
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * shade;
}
