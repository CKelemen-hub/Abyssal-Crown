// Shallow, dark, glossy water over the carved floor. Painted rather than
// simulated: soft reflections of the blossom tree and the moon, rain rings,
// rings around anyone wading (positions come from the room script), and petals
// drifting on top. A thin see-through sheet a few centimetres above the floor.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 deep_color : source_color = vec4(0.02, 0.07, 0.09, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.05, 0.15, 0.17, 1.0);
// How much of the floor shows through (0 = none).
uniform float clarity : hint_range(0.0, 1.0) = 0.32;
uniform float gloss : hint_range(0.0, 1.0) = 0.55;

uniform vec4 reflection_color : source_color = vec4(0.95, 0.42, 0.7, 1.0);
uniform vec2 reflection_center = vec2(0.0, -6.0);
uniform vec2 reflection_size = vec2(7.5, 4.5);
uniform float reflection_strength = 0.35;
uniform vec4 moon_color : source_color = vec4(0.7, 0.88, 1.0, 1.0);
uniform vec2 moon_center = vec2(4.0, -8.0);
uniform vec2 moon_size = vec2(1.5, 2.6);
uniform float moon_strength = 0.45;

uniform vec4 ripple_color : source_color = vec4(0.65, 0.88, 0.92, 1.0);
uniform float ripple_strength = 0.35;
uniform float rain_cell = 1.7;

uniform vec4 petal_color : source_color = vec4(0.98, 0.62, 0.8, 1.0);
uniform float petal_density = 0.05;
uniform vec2 petal_heap_center = vec2(0.0, -10.5);
uniform float pond_radius = 11.6;

// Seconds, from the room script, so wading rings share its clock.
uniform float clock = 0.0;
// xy = position on the floor, z = start time, w = strength.
uniform vec4 ripples[16];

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
	for (int i = 0; i < 3; i++) {
		v += a * noise(p);
		p *= 2.1;
		a *= 0.5;
	}
	return v / 0.875;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	float r = length(p);
	float lines = 0.0;
	vec2 slope = vec2(0.0);

	// Rain: one ring per cell, restarting at a new random spot each cycle.
	vec2 g = floor(p / rain_cell);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 id = g + vec2(float(x), float(y));
			float h = hash(id);
			float t = clock / (1.1 + h * 1.3) + h * 7.0;
			float cycle = floor(t);
			float age = fract(t);
			vec2 c = (id + vec2(hash(id + cycle * 0.37 + 1.1), hash(id + cycle * 0.53 + 2.3))) * rain_cell;
			// Only some cells get a drop each cycle, so the rings stay sparse.
			float active = step(0.6, hash(id + cycle * 0.71 + 5.3));
			vec2 d = p - c;
			float dist = length(d);
			float w = dist - age * 0.7;
			float s = exp(-w * w * 1400.0) * (1.0 - age) * (1.0 - age) * active;
			lines += s * 0.45;
			slope += d / max(dist, 0.001) * (-w * s) * 1.2;
		}
	}

	// Wading: two rings spreading from each recent step.
	for (int i = 0; i < 16; i++) {
		vec4 rp = ripples[i];
		float age = clock - rp.z;
		if (rp.w <= 0.0 || age < 0.0 || age > 2.4) {
			continue;
		}
		vec2 d = p - rp.xy;
		float dist = length(d);
		float fade = 1.0 - age / 2.4;
		fade *= fade * rp.w;
		for (int k = 0; k < 2; k++) {
			float radius = 0.3 + (age - float(k) * 0.3) * 1.15;
			if (radius < 0.3) {
				continue;
			}
			float w = dist - radius;
			float s = exp(-w * w * 450.0) * fade;
			lines += s;
			slope += d / max(dist, 0.001) * (-w * s) * 1.5;
		}
	}

	// Painted reflections of the blossom canopy and the moon, broken into
	// streaks running towards the viewer and wobbled by the rings.
	vec2 wobble = slope * 0.6;
	vec2 rq = (p + wobble - reflection_center) / reflection_size;
	float streak = noise(vec2(p.x * 2.6 + wobble.x * 4.0, p.y * 0.3 + clock * 0.04));
	float refl = (1.0 - smoothstep(0.25, 1.0, length(rq))) * (0.45 + 0.55 * streak);
	vec2 mq = (p + wobble - moon_center) / moon_size;
	float moon = (1.0 - smoothstep(0.15, 1.0, length(mq))) * (0.55 + 0.45 * noise(vec2(p.x * 4.0, p.y * 0.4 - clock * 0.03)));

	// Petals: a heap under the tree, drifts caught along the rim, a scatter elsewhere.
	float density = petal_density;
	density += 0.55 * (1.0 - smoothstep(2.0, 7.5, length(p - petal_heap_center)));
	density += 0.4 * smoothstep(pond_radius - 1.8, pond_radius - 0.3, r) * fbm(p * 0.35);
	density *= 0.35 + 0.95 * smoothstep(0.35, 0.7, fbm(p * 0.22 + 4.0));
	vec2 drift = vec2(sin(clock * 0.05) * 0.5, cos(clock * 0.037) * 0.4);
	float petal = 0.0;
	float shade = 1.0;
	for (int layer = 0; layer < 2; layer++) {
		float cell = layer == 0 ? 0.42 : 0.33;
		vec2 q = (p + drift * (1.0 + float(layer) * 0.6) + wobble * 0.3 + float(layer) * 13.7) / cell;
		vec2 gi = floor(q);
		vec2 f = fract(q);
		float h = hash(gi + float(layer) * 31.0);
		if (h < density) {
			vec2 c = vec2(hash(gi + 5.1), hash(gi + 9.7)) * 0.5 + 0.25;
			float a = hash(gi + 2.9) * 6.2831 + clock * 0.15 * (hash(gi + 4.4) - 0.5);
			vec2 d = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * (f - c);
			float body = length(d / vec2(0.21, 0.12));
			float notch = 1.0 - smoothstep(0.03, 0.06, length(d - vec2(0.21, 0.0)));
			float m = (1.0 - smoothstep(0.85, 1.0, body)) * (1.0 - notch);
			if (m > petal) {
				petal = m;
				shade = 0.78 + 0.3 * hash(gi + 7.7) - 0.15 * smoothstep(0.2, 1.0, body);
			}
		}
	}

	vec3 slope3 = vec3(slope.x, 0.0, slope.y) * (1.0 - petal);
	vec3 world_n = normalize(vec3(0.0, 1.0, 0.0) - slope3 * 2.5);
	NORMAL = normalize((VIEW_MATRIX * vec4(world_n, 0.0)).xyz);

	float depth_tint = smoothstep(0.0, pond_radius, r) * 0.45 + 0.55 * fbm(p * 0.12 + clock * 0.01);
	vec3 water = mix(shallow_color.rgb, deep_color.rgb, depth_tint);
	ALBEDO = mix(water, petal_color.rgb * shade, petal);
	ALPHA = mix(1.0 - clarity, 1.0, max(petal, lines * 0.5));
	ROUGHNESS = mix(1.0 - gloss, 0.85, petal);
	SPECULAR = mix(0.6, 0.1, petal);
	vec3 glow = reflection_color.rgb * refl * reflection_strength + moon_color.rgb * moon * moon_strength;
	glow += ripple_color.rgb * min(lines, 1.5) * ripple_strength;
	EMISSION = mix(glow, petal_color.rgb * shade * 0.22, petal);
}
