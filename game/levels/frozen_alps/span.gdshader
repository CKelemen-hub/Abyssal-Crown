shader_type spatial;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D normal_tex : hint_normal, repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(.35,.265,.2);
varying vec3 local;
void vertex() {
	local = VERTEX;
}
void fragment() {
	float plank = floor(local.x*38./12.);
	float seed = fract(sin(plank*27.75)*4311.68);
	vec2 uv = vec2(local.x*2.41+seed,local.z*.135+seed*4.);
	uv.x += sin(uv.y*13.+seed)*.035 + local.y*.8;
	vec3 streak = texture(grain,uv).rgb;
	float wear = smoothstep(.94,1.72,abs(local.z)+streak.r*.44);
	float fiber = (streak.r*.93+.22) * (.58+seed*.56);
	vec3 grey = vec3(.11,.136,.144);
	ALBEDO = mix(tint,grey,.29+.45*wear) * fiber;
	NORMAL = normalize(NORMAL+vec3((texture(normal_tex,uv).rg-.5)*.27,0.0));
	ROUGHNESS = .68+.2*wear;
	SPECULAR = .22;
}
