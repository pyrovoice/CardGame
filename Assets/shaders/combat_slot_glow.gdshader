shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;

uniform bool unopposed = false;
uniform vec4 tint : source_color = vec4(0.35, 0.8, 1.0, 0.55);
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
	vec2 p = abs(UV * 2.0 - 1.0);
	float border = max(p.x, p.y);
	float halo = smoothstep(0.78, 0.94, border) * (1.0 - smoothstep(0.97, 1.0, border));
	vec3 color = tint.rgb;
	float opacity = tint.a * halo;
	if (unopposed) {
		float line_opacity = (1.0 - smoothstep(0.006, 0.014, abs(local_position.y)))
			* (1.0 - smoothstep(-0.01, 0.01, edge.x));
		color = mix(color, vec3(0.2, 0.6, 1.0), line_opacity);
		opacity = max(opacity, line_opacity);
	}
	ALBEDO = color;
	EMISSION = color * 0.7;
	ALPHA = opacity;
}
