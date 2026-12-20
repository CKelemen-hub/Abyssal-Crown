// The ledge around the pond: dark wet moss and grass, a ring of worn paving next
// to the rim, and the paved path out. Painted from the world position (no
// textures); a little gloss so the lanterns glint on the wet ground.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D grass_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D grass_roughness : filter_linear_mipmap, repeat_enable;
uniform sampler2D moss_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D moss_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D moss_roughness : filter_linear_mipmap, repeat_enable;
uniform sampler2D stone_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D stone_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D stone_roughness : filter_linear_mipmap, repeat_enable;
uniform float use_pbr = 0.0;
uniform float use_moss_pbr = 0.0;

uniform vec4 moss_dark : source_color = vec4(0.04, 0.09, 0.08, 1.0);
uniform vec4 moss_light : source_color = vec4(0.09, 0.19, 0.13, 1.0);
uniform vec4 earth_color : source_color = vec4(0.07, 0.08, 0.08, 1.0);
uniform vec4 paving_color : source_color = vec4(0.19, 0.25, 0.25, 1.0);
uniform vec4 grout_color : source_color = vec4(0.03, 0.06, 0.06, 1.0);
uniform float paving_inner = 12.3;
uniform float paving_outer = 14.0;
// The path out: start point, direction (normalised), length and width.
uniform vec2 path_start = vec2(7.8, -8.7);
uniform vec2 path_dir = vec2(0.669, -0.743);
uniform float path_length = 10.0;
uniform float path_width = 2.6;

varying vec3 wpos;
varying vec3 wnormal;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v / 0.9375;
}

// Stone colour and grout for flagstones on a grid; q in metres, cell sizes in metres.
vec4 flagstones(vec2 q, vec2 cell) {
	vec2 g = floor(q / cell);
	// Offset every other row like laid paving.
	q.x += mod(g.y, 2.0) * cell.x * 0.5;
	g = floor(q / cell);
	vec2 f = fract(q / cell);
	float edge = min(min(f.x, 1.0 - f.x) * cell.x, min(f.y, 1.0 - f.y) * cell.y);
	float h = hash(g);
	return vec4(paving_color.rgb * (0.75 + 0.45 * h), edge);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 p = wpos.xz;
	float r = length(p);
	float n = fbm(p * 0.45);
	float n2 = fbm(p * 2.4 + 7.0);
	// Grass strokes: noise stretched along one direction, like brush marks.
	float strokes = noise(vec2(p.x * 7.0 + p.y * 2.0, p.y * 1.2 - p.x * 0.4));
	vec3 col = mix(moss_dark.rgb, moss_light.rgb, smoothstep(0.35, 0.75, n));
	col *= 0.8 + 0.25 * n2 + 0.15 * strokes;
	col = mix(col, earth_color.rgb, smoothstep(0.62, 0.8, n2) * 0.6);
	float rough = 0.75;
	vec3 nmap = vec3(0.5, 0.5, 1.0);
	float wobble = (n - 0.5) * 1.6;
	if (use_pbr > 0.5) {
		vec2 guv = p * 0.24;
		vec3 gtex = texture(grass_albedo, guv).rgb;
		vec3 grass_col = mix(col, gtex * vec3(0.24, 0.30, 0.28), 0.68);
		float grass_rough = mix(0.52, 0.88, texture(grass_roughness, guv).r);
		vec3 grass_nm = texture(grass_normal, guv).rgb;
		if (use_moss_pbr > 0.5) {
			vec2 muv = p * 0.30;
			vec3 mtex = texture(moss_albedo, muv).rgb;
			// Moody dark-fantasy nocturnal moss tint (never neon bright).
			vec3 moss_col = mix(col, mtex * vec3(0.16, 0.27, 0.22), 0.72);
			float moss_rough = mix(0.38, 0.74, texture(moss_roughness, muv).r);
			vec3 moss_nm = texture(moss_normal, muv).rgb;
			// Damp forest moss hugs the pond rim and weaves into organic ground patches.
			float rim_moss = 1.0 - smoothstep(paving_inner, paving_outer + 2.4, r + wobble * 0.6);
			float moss_mask = clamp(max(rim_moss * 0.88, smoothstep(0.42, 0.72, n)), 0.0, 1.0);
			col = mix(grass_col, moss_col, moss_mask);
			rough = mix(grass_rough, moss_rough, moss_mask);
			nmap = mix(grass_nm, moss_nm, moss_mask);
		} else {
			col = grass_col;
			rough = grass_rough;
			nmap = grass_nm;
		}
	}

	// Paving ring next to the rim, overgrown in patches.
	float pave = (1.0 - smoothstep(paving_outer - 0.3, paving_outer + 0.3, r + wobble));
	// Paved path out to the cliff edge.
	vec2 rel = p - path_start;
	float along = dot(rel, path_dir);
	float across = dot(rel, vec2(-path_dir.y, path_dir.x));
	float path = (1.0 - smoothstep(path_width * 0.5 - 0.2, path_width * 0.5 + 0.2, abs(across) + wobble * 0.3))
			* step(-1.0, along) * (1.0 - smoothstep(path_length - 1.0, path_length, along));
	pave = max(pave, path);
	pave *= 1.0 - smoothstep(0.55, 0.75, n2 * 0.55 + n * 0.55);
	if (pave > 0.001) {
		vec4 stones;
		if (path > 0.5) {
			stones = flagstones(vec2(across + 10.0, along), vec2(0.85, 0.7));
		} else {
			float ang = atan(p.y, p.x) / 6.28318 + 0.5;
			float ring = floor((r - paving_inner) / 0.85);
			float count = floor(6.28318 * (paving_inner + (ring + 0.5) * 0.85) / 1.05);
			vec2 cell = vec2(ang * count, (r - paving_inner) / 0.85);
			vec2 f = fract(cell);
			float edge = min(min(f.x, 1.0 - f.x) * 1.05, min(f.y, 1.0 - f.y) * 0.85);
			stones = vec4(paving_color.rgb * (0.75 + 0.45 * hash(floor(cell))), edge);
		}
		vec3 stone = stones.rgb * (0.85 + 0.3 * n2);
		float srough = 0.45;
		if (use_pbr > 0.5) {
			vec2 suv = p * 0.35;
			vec3 stex = texture(stone_albedo, suv).rgb;
			stone = mix(stone, stex * vec3(0.32, 0.40, 0.42), 0.6);
			srough = mix(0.28, 0.62, texture(stone_roughness, suv).r);
			nmap = mix(nmap, texture(stone_normal, suv).rgb, pave);
		}
		stone = mix(grout_color.rgb, stone, smoothstep(0.03, 0.08, stones.a));
		col = mix(col, stone, pave);
		rough = mix(rough, srough, pave);
	}
	// Steep ground (slopes, bumps) darker, like shadowed earth.
	col *= mix(0.6, 1.0, smoothstep(0.6, 0.95, wnormal.y));
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = 0.4;
	if (use_pbr > 0.5) {
		NORMAL_MAP = nmap;
		NORMAL_MAP_DEPTH = 0.75;
	}
}
