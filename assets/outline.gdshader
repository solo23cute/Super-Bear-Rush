shader_type spatial;
render_mode cull_front, unshaded, depth_draw_opaque;

uniform float width : hint_range(0.0, 0.06) = 0.012;
uniform vec4 color : source_color = vec4(0.13, 0.07, 0.03, 1.0);

void vertex() {
	VERTEX += NORMAL * width;
}

void fragment() {
	ALBEDO = color.rgb;
}
