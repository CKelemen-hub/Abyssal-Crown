// Champion card portrait: completely still and sharp at rest (hover_weight = 0).
// As hover_weight rises to 1 it floats gently, zooms in a little, and gets
// brighter and more saturated. From the Abyssal Crown select-screen spec.
shader_type canvas_item;

uniform float hover_weight : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	// Bobs up to 8 px, only while hovered.
	float float_offset = sin(TIME * 1.5708) * -4.0 - 4.0;
	VERTEX.y += float_offset * hover_weight;
}

void fragment() {
	// Zoom toward the centre.
	vec2 centered_uv = UV - vec2(0.5);
	float zoom = mix(1.0, 0.955, hover_weight);
	vec2 sampled_uv = centered_uv * zoom + vec2(0.5);
	vec4 tex = texture(TEXTURE, sampled_uv);

	float brightness = mix(1.06, 1.16, hover_weight);
	float saturation = mix(1.10, 1.25, hover_weight);
	float contrast = mix(1.05, 1.08, hover_weight);

	vec3 col = tex.rgb * brightness;
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(luma), col, saturation);
	col = (col - 0.5) * contrast + 0.5;

	COLOR = vec4(clamp(col, 0.0, 1.0), tex.a);
}
