// Full-screen desaturation: drains the colour from everything drawn beneath
// this layer. `amount` 0 = normal, 1 = grey.
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float amount = 0.0;
// Slight extra contrast while grey, so the frame doesn't look washed out.
uniform float contrast = 0.15;

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	float grey = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 g = vec3(grey);
	g = (g - 0.5) * (1.0 + contrast * amount) + 0.5;
	COLOR = vec4(mix(c, max(g, vec3(0.0)), amount), 1.0);
}
