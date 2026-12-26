shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;

uniform bool unopposed = false;
uniform vec2 rectangle_size = vec2(0.55, 0.89);
uniform bool clip_enabled = false;
uniform vec3 overflow_normal = vec3(1.0, 0.0, 0.0);
uniform float overflow_min = 0.0;
uniform float overflow_max = 0.0;

varying vec3 world_position;
varying vec2 local_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local_position = VERTEX.xz;
}

void fragment() {
	float coordinate = dot(world_position, overflow_normal);
	if (clip_enabled && (coordinate < overflow_min || coordinate > overflow_max)) {
		discard;
	}
	vec2 edge = abs(local_position) - rectangle_size * 0.5;
	float distance_to_edge = abs(max(edge.x, edge.y));
	vec3 color = vec3(1.0, 0.85, 0.2);
	float opacity = 0.8 * exp(-distance_to_edge * distance_to_edge / 0.0006);
	if (unopposed) {
		float line_opacity = (1.0 - smoothstep(0.006, 0.014, abs(local_position.y)))
			* (1.0 - smoothstep(-0.01, 0.01, edge.x));
		color = mix(color, vec3(0.2, 0.6, 1.0), line_opacity);
		opacity = max(opacity, line_opacity);
	}
	ALBEDO = color;
	EMISSION = color * opacity;
	ALPHA = opacity;
}
