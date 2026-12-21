shader_type spatial;

uniform sampler2D cracks : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D frost : hint_normal, repeat_enable, filter_linear_mipmap;
varying vec3 p;
void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}

void fragment() {
	vec2 uv = vec2(p.x + p.z*.72, p.y*.48 + p.z*.23);
	vec3 ice = texture(cracks,uv*.31).rgb;
	vec2 streak = texture(frost,uv*vec2(.64,.13)).xy - .5;
	NORMAL = normalize(NORMAL + vec3(streak*.48,0.0));
	float rim = pow(1.0-clamp(dot(VIEW,NORMAL),0.0,1.0),2.5);
	float blue = .26 + .74 * smoothstep(-.68,2.8,p.y);
	ALBEDO = vec3(.016,.049,.064) + ice*.13;
	ROUGHNESS = .21+ice.r*.26;
	EMISSION = vec3(.031,.088,.109) * (blue*(.41+ice.r)+rim*.76);
}
