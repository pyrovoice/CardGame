shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform sampler2D card_texture : source_color, filter_linear, repeat_disable;

void fragment() {
	vec2 texel = 1.0 / vec2(textureSize(card_texture, 0));
	vec2 dx = dFdx(UV);
	vec2 dy = dFdy(UV);
	vec4 color = vec4(0.0);
	if (max(length(dx / texel), length(dy / texel)) > 1.0) {
		// Viewport textures have no mip chain. Integrate the screen-pixel footprint
		// to reduce shimmering when a high-resolution card is displayed small.
		for (int y = 0; y < 4; y++) {
			for (int x = 0; x < 4; x++) {
				vec2 offset = (vec2(float(x), float(y)) + 0.5) / 4.0 - 0.5;
				color += texture(card_texture, UV + dx * offset.x + dy * offset.y);
			}
		}
		color /= 16.0;
	} else {
		color = texture(card_texture, UV);
	}
	ALBEDO = color.rgb;
	ALPHA = color.a;
}
