shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform vec4 tint : source_color = vec4(0.35, 0.8, 1.0, 0.55);
uniform float opacity : hint_range(0.0, 1.0) = 0.0;
uniform bool ellipse = false;

void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0);
	float edge = ellipse ? length(p) : max(p.x, p.y);
	float halo = smoothstep(0.78, 0.94, edge) * (1.0 - smoothstep(0.97, 1.0, edge));
	ALBEDO = tint.rgb;
	EMISSION = tint.rgb * 0.7;
	ALPHA = tint.a * opacity * halo;
}
