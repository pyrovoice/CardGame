shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_test_disabled;

uniform vec4 tint : source_color = vec4(1.0);
uniform vec3 overflow_normal = vec3(1.0, 0.0, 0.0);
uniform float overflow_min = 0.0;
uniform float overflow_max = 0.0;

varying vec3 overflow_world_position;

void vertex() {
	overflow_world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float coordinate = dot(overflow_world_position, overflow_normal);
	if (coordinate < overflow_min || coordinate > overflow_max) {
		discard;
	}
	ALBEDO = tint.rgb;
	ALPHA = tint.a;
}
