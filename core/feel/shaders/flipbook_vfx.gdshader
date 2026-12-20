// AAA 4x4 Flipbook VFX shader with smooth inter-frame cross-fade interpolation
// so 16-frame painted/video-extracted sprite sheets play silky smooth at 60fps.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D flipbook : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float energy = 1.65;
uniform float progress = 0.0; // 0..1 across all 16 frames
uniform float fade = 1.0;
uniform float grid = 4.0;
uniform float billboard = 1.0; // 1 = camera-facing billboard, 0 = world/floor aligned

void vertex() {
	if (billboard > 0.5) {
		mat4 mv = VIEW_MATRIX * MODEL_MATRIX;
		vec3 scale_vec = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
		mv[0] = vec4(scale_vec.x, 0.0, 0.0, 0.0);
		mv[1] = vec4(0.0, scale_vec.y, 0.0, 0.0);
		mv[2] = vec4(0.0, 0.0, scale_vec.z, 0.0);
		MODELVIEW_MATRIX = mv;
	}
}

vec4 sample_frame(float idx, vec2 uv) {
	float col = mod(idx, grid);
	float row = floor(idx / grid);
	vec2 cell_uv = (vec2(col, row) + uv) / grid;
	return texture(flipbook, cell_uv);
}

void fragment() {
	float total = grid * grid;
	float f = clamp(progress, 0.0, 0.9999) * (total - 1.0);
	float i0 = floor(f);
	float i1 = min(i0 + 1.0, total - 1.0);
	float blend = fract(f);

	vec4 c0 = sample_frame(i0, UV);
	vec4 c1 = sample_frame(i1, UV);
	vec4 c = mix(c0, c1, blend);

	vec3 col = c.rgb * tint.rgb * energy * c.a * fade;
	ALBEDO = col;
	ALPHA = clamp(c.a * fade, 0.0, 1.0);
}
