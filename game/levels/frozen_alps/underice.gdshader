shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

// A broken lake, low moving vapour and drifting ice motes share world coordinates.
uniform bool mist = false;
uniform sampler2D cracks : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 pos;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 rand2(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031,0.1030,0.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.xx+q.yz)*q.zy);
}

float field(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(rand2(i).x,rand2(i+vec2(1,0)).x,f.x),
		mix(rand2(i+vec2(0,1)).x,rand2(i+1.).x,f.x),f.y);
}

void fragment() {
	vec2 uv = pos.xz;
	float area = smoothstep(-15.,-1.,uv.x) * smoothstep(3.,9.,uv.y);
	float t = TIME * 0.085;
	if (mist) {
		vec2 p = uv * vec2(.36,.62) + vec2(t,-.28*t);
		float n = field(p)*.51+field(p*2.14+t)*.29+field(p*4.51)*.15+field(p*11.)*.05;
		float wisp = field(uv*.18+vec2(.16*t,0.));
		ALBEDO = vec3(.147,.209,.235);
		ALPHA = area * smoothstep(.37,.86,n) * wisp * .203;
	} else {
		vec2 p = uv * .24 + .105*field(uv*.9) + .024*field(uv*6.);
		float a = 8.;
		float b = 8.;
		for (int x=-1; x<=1; x++) {
			for (int y=-1; y<=1; y++) {
				vec2 c = floor(p) + vec2(float(x),float(y));
				float d = length(c+rand2(c)-p);
				b = min(b,max(a,d));
				a = min(a,d);
			}
		}
		float ridge = 1.0-smoothstep(.0,.033,b-a);
		float f = field(uv*.53);
		vec3 tex = texture(cracks,uv*.112).rgb;
		ALBEDO = (vec3(.003,.008,.015) + tex*.038 + vec3(.052,.102,.14)*ridge*f) * (.31+f);
		ALPHA = area;
	}
}
