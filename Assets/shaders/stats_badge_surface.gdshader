shader_type spatial;
// The badge canvas has an opaque background. Keep it in the opaque depth
// pass so transparent card sorting cannot draw the card over its own badge.
render_mode unshaded, shadows_disabled;

uniform sampler2D card_texture : source_color, filter_linear, repeat_disable;
uniform bool overflow_clip_enabled = false;
uniform vec3 overflow_normal = vec3(1.0, 0.0, 0.0);
uniform float overflow_min = 0.0;
uniform float overflow_max = 0.0;

varying vec3 overflow_world_position;

void vertex() {
	overflow_world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float overflow_coordinate = dot(overflow_world_position, overflow_normal);
	if (overflow_clip_enabled && (overflow_coordinate < overflow_min || overflow_coordinate > overflow_max)) {
		discard;
	}
	vec2 texel = 1.0 / vec2(textureSize(card_texture, 0));
	vec2 dx = dFdx(UV);
	vec2 dy = dFdy(UV);
	vec3 color = vec3(0.0);
	if (max(length(dx / texel), length(dy / texel)) > 1.0) {
		for (int y = 0; y < 4; y++) {
			for (int x = 0; x < 4; x++) {
				vec2 offset = (vec2(float(x), float(y)) + 0.5) / 4.0 - 0.5;
				color += texture(card_texture, UV + dx * offset.x + dy * offset.y).rgb;
			}
		}
		color /= 16.0;
	} else {
		color = texture(card_texture, UV).rgb;
	}
	ALBEDO = color;
}
