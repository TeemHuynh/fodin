shader_type canvas_item;

uniform sampler2D mask_tex : filter_nearest;

uniform bool top_equipped = false;
uniform vec4 top_primary : source_color = vec4(1.0);
uniform vec4 top_shadow : source_color = vec4(0.82, 0.86, 0.94, 1.0);

uniform bool bottom_equipped = false;
uniform vec4 bottom_primary : source_color = vec4(1.0);
uniform vec4 bottom_shadow : source_color = vec4(0.82, 0.86, 0.94, 1.0);

uniform bool shoes_equipped = false;
uniform vec4 shoes_primary : source_color = vec4(1.0);
uniform vec4 shoes_shadow : source_color = vec4(0.82, 0.86, 0.94, 1.0);

uniform bool gloves_equipped = false;
uniform vec4 gloves_primary : source_color = vec4(1.0);
uniform vec4 gloves_shadow : source_color = vec4(0.82, 0.86, 0.94, 1.0);

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec4 m = texture(mask_tex, UV);
	vec3 col = base.rgb;

	// Crisp 3-band Trickster cel-shading helper: deep shadow edge, rich base, bright anime highlight!
	// Magenta (R > 0.05 && B > 0.05) = Gloves/Hands region
	if (m.r > 0.05 && m.b > 0.05) {
		if (gloves_equipped) {
			float t = clamp((m.r - 0.55) / 0.40, 0.0, 1.0);
			vec3 hi = min(gloves_primary.rgb * 1.18 + vec3(0.05), vec3(1.0));
			col = t > 0.78 ? mix(gloves_primary.rgb, hi, (t - 0.78) / 0.22) : mix(gloves_shadow.rgb, gloves_primary.rgb, t / 0.78);
		}
	} else if (m.r > 0.05) {
		// Red = Top / Overall upper body (soft cel-highlight + subtle collar/hem polish)
		if (top_equipped) {
			float t = clamp((m.r - 0.42) / 0.54, 0.0, 1.0);
			vec3 hi = min(top_primary.rgb * 1.16 + vec3(0.06), vec3(1.0));
			vec3 deep = top_shadow.rgb * 0.84;
			if (t > 0.82) {
				col = mix(top_primary.rgb, hi, (t - 0.82) / 0.18);
			} else if (t < 0.24) {
				col = mix(deep, top_shadow.rgb, t / 0.24);
			} else {
				col = mix(top_shadow.rgb, top_primary.rgb, (t - 0.24) / 0.58);
			}
		}
	} else if (m.g > 0.05) {
		// Green = Bottom / Overall lower body (rich cel contrast + stitched waist/hem sheen)
		if (bottom_equipped) {
			float t = clamp((m.g - 0.42) / 0.54, 0.0, 1.0);
			vec3 hi = min(bottom_primary.rgb * 1.15 + vec3(0.05), vec3(1.0));
			vec3 deep = bottom_shadow.rgb * 0.84;
			if (t > 0.80) {
				col = mix(bottom_primary.rgb, hi, (t - 0.80) / 0.20);
			} else if (t < 0.24) {
				col = mix(deep, bottom_shadow.rgb, t / 0.24);
			} else {
				col = mix(bottom_shadow.rgb, bottom_primary.rgb, (t - 0.24) / 0.56);
			}
		}
	} else if (m.b > 0.05) {
		// Blue = Shoes / Boots / Sandals (glossy toe highlight + grounded sole depth)
		if (shoes_equipped) {
			float t = clamp((m.b - 0.48) / 0.48, 0.0, 1.0);
			vec3 hi = min(shoes_primary.rgb * 1.20 + vec3(0.06), vec3(1.0));
			col = t > 0.72 ? mix(shoes_primary.rgb, hi, (t - 0.72) / 0.28) : mix(shoes_shadow.rgb * 0.86, shoes_primary.rgb, t / 0.72);
		}
	}

	COLOR = vec4(col, base.a) * COLOR;
}
