shader_type spatial;
render_mode unshaded, cull_disabled, blend_add;

// Super Bear Rush portal halo (ROUND 10) — a soft additive glow
// disc that sits just behind the swirl surface and bleeds light
// past the brick ring's silhouette, the fake-bloom half of the
// portal's glow (the renderer is GL Compatibility: no post glow).
// The real light spill on the ground and bricks comes from the
// portal's OmniLight3D; this halo is the visible bloom in the air.

uniform vec4 glow_color : source_color = vec4(0.30, 0.72, 1.0, 1.0);
uniform float intensity = 1.0;

void fragment() {
	vec2 c = UV - vec2(0.5);
	float r = length(c) * 2.0;
	float a = clamp(1.0 - r, 0.0, 1.0);
	a = a * a;
	ALBEDO = glow_color.rgb * intensity;
	ALPHA = a * 0.5 * intensity;
}
