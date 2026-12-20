// Vefects - direct lighting of the candle wax shaders (SH_Vefects_Candle_Wax_01 / _VC_01): Unity URP 17 Lit,
// specular setup (UniversalFragmentPBR) plus the Amplify "Transmission" term, per light.
//
// URP, per light:  radiance = light color * distance attenuation * shadow * NdotL
//                  color += radiance * (diffuse + specular * DirectBRDFSpecular)      (no 1 / PI)
//                  color += BaseColor * max(0, -NdotL) * light color * distance attenuation
//                           * lerp(1, shadow, _TransmissionShadow) * TransmissionColor
// Godot's LIGHT_COLOR carries a PI factor for its own BRDFs, so URP's light color is LIGHT_COLOR / PI. Godot
// multiplies DIFFUSE_LIGHT by ALBEDO (= URP's brdf diffuse = base color * (1 - specular)) afterwards, so the
// transmission (scaled by the unscaled base color in URP) is divided by (1 - specular) here.
// Godot's built-in BACKLIGHT is not used: it adds (1 - NdotL) of the light (also on the lit side), URP's
// transmission only max(0, -NdotL); BACKLIGHT made the white wax glow on every face.
// Ambient light and reflections stay Godot's own (fragment() sets SPECULAR / ROUGHNESS for them).
//
// fragment() must set: wax_spec (URP specular value), wax_roughness2 (URP roughness^2), wax_transmission
// (TransmissionColor / (1 - specular)).

/** Amplify "Transmission Shadow": how much the shadows darken the transmission (0 = not at all). */
uniform float transmission_shadow : hint_range(0.0, 1.0) = 0.5;

varying float wax_spec;
varying float wax_roughness2;
varying vec3 wax_transmission;

void light() {
	float n_dot_l_raw = dot(NORMAL, LIGHT);
	float n_dot_l = clamp(n_dot_l_raw, 0.0, 1.0);
	vec3 light_color = LIGHT_COLOR / PI;
	vec3 radiance = light_color * ATTENUATION * n_dot_l;
	DIFFUSE_LIGHT += radiance;

	// URP DirectBRDFSpecular (minimalist CookTorrance).
	float roughness = sqrt(wax_roughness2);
	vec3 h = normalize(LIGHT + VIEW);
	float no_h = clamp(dot(NORMAL, h), 0.0, 1.0);
	float lo_h = clamp(dot(LIGHT, h), 0.0, 1.0);
	float d = no_h * no_h * (wax_roughness2 - 1.0) + 1.00001;
	float spec_term = wax_roughness2 / ((d * d) * max(0.1, lo_h * lo_h) * (roughness * 4.0 + 2.0));
	SPECULAR_LIGHT += wax_spec * spec_term * radiance * SPECULAR_AMOUNT;

	// Transmission. Directional lights: ATTENUATION is the shadow. Omni / spot lights: distance attenuation times
	// shadow (the demo's candle lights have no shadows).
	float att_t = LIGHT_IS_DIRECTIONAL ? mix(1.0, ATTENUATION, transmission_shadow) : ATTENUATION;
	DIFFUSE_LIGHT += light_color * att_t * max(0.0, -n_dot_l_raw) * wax_transmission;
}
