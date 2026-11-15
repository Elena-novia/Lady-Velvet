shader_type canvas_item;

uniform float blur_px : hint_range(0.0, 4.0, 0.1) = 0.0;

vec4 premultiply(vec4 sample_color) {
	return vec4(sample_color.rgb * sample_color.a, sample_color.a);
}

void fragment() {
	if (blur_px <= 0.001) {
		COLOR = texture(TEXTURE, UV);
	} else {
		// Screen-space offsets keep the radius consistent across sprite scales.
		vec2 dx = dFdx(UV) * blur_px;
		vec2 dy = dFdy(UV) * blur_px;
		vec4 blurred = premultiply(texture(TEXTURE, UV)) * 4.0;
		blurred += (premultiply(texture(TEXTURE, UV + dx)) + premultiply(texture(TEXTURE, UV - dx))
			+ premultiply(texture(TEXTURE, UV + dy)) + premultiply(texture(TEXTURE, UV - dy))) * 2.0;
		blurred += premultiply(texture(TEXTURE, UV + dx + dy)) + premultiply(texture(TEXTURE, UV - dx - dy))
			+ premultiply(texture(TEXTURE, UV + dx - dy)) + premultiply(texture(TEXTURE, UV - dx + dy));
		blurred /= 16.0;
		COLOR = blurred.a > 0.0001 ? vec4(blurred.rgb / blurred.a, blurred.a) : vec4(0.0);
	}
}
