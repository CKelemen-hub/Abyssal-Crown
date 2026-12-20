// The pond's floor: worn stone tiles laid in rings around a carved centre
// stone, with bands of carved glyphs, seen faintly through the shallow water.
// Painted from the world position, so it needs no textures.
shader_type spatial;
render_mode diffuse_burley, specular_disabled;

uniform sampler2D stone_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D stone_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float use_pbr = 0.0;

uniform vec4 stone_color : source_color = vec4(0.2, 0.27, 0.27, 1.0);
uniform vec4 grout_color : source_color = vec4(0.04, 0.07, 0.08, 1.0);
uniform vec4 carve_color : source_color = vec4(0.07, 0.12, 0.13, 1.0);
uniform vec4 moss_color : source_color = vec4(0.1, 0.2, 0.15, 1.0);
uniform float centre_radius = 1.8;
uniform float ring_width = 1.25;
uniform float tile_length = 1.6;

varying vec3 wpos;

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

// 1 on a thin carved line at distance `d` from the shape edge.
float groove(float d, float width) {
	return 1.0 - smoothstep(width * 0.5, width, abs(d));
}

// A carved glyph inside a tile; q is in metres from the tile centre.
float glyph(vec2 q, float kind, vec2 half_size) {
	float s = min(half_size.x, half_size.y);
	if (kind < 0.25) {
		// Nested squares.
		float box = max(abs(q.x) / half_size.x, abs(q.y) / half_size.y) * s;
		return max(groove(box - s * 0.62, 0.05), groove(box - s * 0.32, 0.05));
	} else if (kind < 0.5) {
		// Ring with a dot.
		float r = length(q);
		return max(groove(r - s * 0.55, 0.05), 1.0 - smoothstep(0.06, 0.1, r));
	} else if (kind < 0.75) {
		// Crossed lines.
		float a = groove(q.x - q.y * 0.6, 0.06);
		float b = groove(q.x + q.y * 0.6, 0.06);
		float inside = step(max(abs(q.x) / half_size.x, abs(q.y) / half_size.y), 0.7);
		return max(a, b) * inside;
	}
	// Zigzag band.
	float z = abs(fract(q.x * 2.2) - 0.5) * 0.5 - 0.12;
	return groove(q.y - z, 0.06) * step(abs(q.x), half_size.x * 0.75);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float wear = fbm(p * 1.3);
	vec3 col;
	float edge;
	float carve = 0.0;

	if (r < centre_radius) {
		// Round carved centre stone: rings and eight spokes.
		col = stone_color.rgb * 1.08;
		carve = max(groove(r - centre_radius * 0.78, 0.07), groove(r - centre_radius * 0.45, 0.06));
		float spoke = abs(fract(ang / 6.28318 * 8.0) - 0.5);
		carve = max(carve, groove(spoke * r * 0.785, 0.05) * step(centre_radius * 0.45, r) * step(r, centre_radius * 0.78));
		edge = centre_radius - r;
	} else {
		float rr = (r - centre_radius) / ring_width;
		float ring = floor(rr);
		float rf = fract(rr);
		float mid_r = centre_radius + (ring + 0.5) * ring_width;
		float count = max(6.0, floor(6.28318 * mid_r / tile_length));
		float a01 = ang / 6.28318 + 0.5 + hash(vec2(ring, 3.7));
		float tile = floor(a01 * count);
		float tf = fract(a01 * count);
		float h = hash(vec2(ring, mod(tile, count)));
		float arc = 6.28318 * mid_r / count;
		edge = min(min(tf, 1.0 - tf) * arc, min(rf, 1.0 - rf) * ring_width);
		col = stone_color.rgb * (0.78 + 0.4 * h);
		vec2 q = vec2((tf - 0.5) * arc, (rf - 0.5) * ring_width);
		vec2 half_size = vec2(arc, ring_width) * 0.5;
		// Every tile in rings 2 and 6 is carved (glyph bands); elsewhere a few are.
		bool band = abs(ring - 2.0) < 0.5 || abs(ring - 6.0) < 0.5;
		if (band || h > 0.8) {
			carve = glyph(q, fract(h * 7.31 + ring * 0.37), half_size);
		}
		// Some tiles sit a little lower and darker (sunken, broken).
		col *= h < 0.08 ? 0.7 : 1.0;
	}
	if (use_pbr > 0.5) {
		vec2 suv = p * 0.32;
		vec3 stex = texture(stone_albedo, suv).rgb;
		col = mix(col, stex * vec3(0.32, 0.42, 0.44), 0.55);
		NORMAL_MAP = texture(stone_normal, suv).rgb;
		NORMAL_MAP_DEPTH = 0.65;
	}
	col *= 0.82 + 0.36 * wear;
	col = mix(col, carve_color.rgb, carve * 0.85);
	float grout = 1.0 - smoothstep(0.025, 0.07, edge);
	col = mix(col, grout_color.rgb, grout);
	float moss = smoothstep(0.55, 0.8, fbm(p * 0.6 + 9.0)) * (0.4 + 0.6 * grout);
	col = mix(col, moss_color.rgb, moss * 0.7);
	ALBEDO = col;
	ROUGHNESS = 0.72;
}
