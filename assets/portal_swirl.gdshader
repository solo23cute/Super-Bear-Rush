shader_type spatial;
render_mode unshaded, cull_disabled;

// Super Bear Rush portal energy (ROUND 10) — an original swirling
// vortex that fills Solo's round brick ring: spiral arms turning
// around a bright core, with a lit rim where the energy meets the
// bricks. The course script drives it through the uniforms:
// dormant (locked) = dark slate, slow, dim; open = bright cyan,
// full spin; entry flare = intensity pushed high for a breath.
// Fully opaque inside the circle (rim clipped with discard) so it
// occludes whatever stands behind the ring like a real doorway.

uniform vec4 color_deep : source_color = vec4(0.02, 0.30, 0.85, 1.0);
uniform vec4 color_bright : source_color = vec4(0.35, 0.85, 1.0, 1.0);
uniform vec4 color_core : source_color = vec4(0.92, 1.0, 1.0, 1.0);
uniform float intensity = 1.0;
uniform float speed = 1.0;
uniform float arms = 3.0;

void fragment() {
	vec2 c = UV - vec2(0.5);
	float r = length(c) * 2.0;
	if (r > 1.0) {
		discard;
	}
	float ang = atan(c.y, c.x);
	float t = TIME * speed;
	// spiral arms winding as they run outward, turning with time;
	// a finer counter-filament keeps the surface alive up close.
	// (integer arm counts keep the pattern seamless at the atan seam)
	float spiral = sin(ang * arms - t * 2.6 + r * 7.0);
	float fil = sin(ang * (arms * 2.0) + t * 3.4 - r * 13.0) * 0.5 + 0.5;
	float bands = (0.5 + 0.5 * spiral) * 0.75 + fil * 0.25;
	// bright core in the middle, deep colour toward the rim
	float core = smoothstep(0.62, 0.0, r);
	vec3 col = mix(color_deep.rgb, color_bright.rgb, bands * (1.0 - r * 0.55));
	col = mix(col, color_core.rgb, core * core);
	// a bright rim ring where the energy meets the brick
	float rim = smoothstep(0.84, 0.985, r);
	col += color_bright.rgb * rim * 0.8;
	ALBEDO = col * intensity * (0.72 + 0.55 * core + 0.25 * bands);
}
