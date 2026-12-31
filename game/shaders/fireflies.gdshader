shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
#include "beam.gdshaderinc"
// Small green lights that live only in the dark, never near the edge of the light: that one is gold and means something.
varying float glow;
void vertex() {
	float s = float(INSTANCE_ID);
	float r1 = fract(sin(s * 12.9898) * 43758.5453);
	float r2 = fract(sin(s * 78.233) * 24634.6345);
	vec3 p = MODEL_MATRIX[3].xyz;
	float t = TIME * (0.25 + 0.2 * r1) + r2 * 40.0;
	p += vec3(0.8 * sin(t) + 0.4 * sin(t * 2.3 + s), 0.45 + 0.35 * sin(t * 1.3 + s) + 0.12 * sin(t * 4.0), 0.6 * cos(t * 0.8 + s));
	glow = smoothstep(0.25, 0.95, sin(TIME * (0.7 + 0.5 * r2) + r1 * TAU)) * smoothstep(1.15, 1.6, beam_on > 0.02 ? length((p.xz - beam_c) / (beam_r * beam_on)) : 9.0) * (1.0 - dawn);
	VERTEX = p + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * 0.20;
	MODELVIEW_MATRIX = VIEW_MATRIX;
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.62, 1.0, 0.25) * glow * (pow(max(1.0 - d, 0.0), 3.0) * 0.45 + smoothstep(0.20, 0.08, d) * 0.9);
}
