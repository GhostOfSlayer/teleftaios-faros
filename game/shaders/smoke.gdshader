shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
#include "beam.gdshaderinc"
// Someone has a fire going: smoke that exists only inside the light. Each instance waits at its chimney.
uniform float strength = 1.0;
varying float veil;
varying vec3 wp;
void vertex() {
	float s = float(INSTANCE_ID);
	float r1 = fract(sin(s * 12.9898) * 43758.5453);
	vec3 p = MODEL_MATRIX[3].xyz;
	float d = beam_on > 0.02 ? length((p.xz - beam_c) / (beam_r * beam_on)) : 9.0;
	float k = fract(TIME * 0.085 + s * 0.1);
	p.y += k * 2.4;
	p.x += 0.95 * k * k + 0.16 * k * sin(TIME * 0.7 + s * 1.7);
	p.z += 0.12 * k * sin(TIME * 0.5 + s * 2.9);
	veil = strength * smoothstep(1.0, 0.86, d) * smoothstep(0.0, 0.12, k) * (1.0 - k) * (1.0 - k) * (1.0 - dawn);
	float a = r1 * TAU + TIME * (r1 - 0.5) * 0.5;
	vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * (0.22 + 0.85 * k);
	wp = p;
	VERTEX = p + INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y;
	MODELVIEW_MATRIX = VIEW_MATRIX;
}
void fragment() {
	vec2 q = UV - 0.5;
	float d = length(q) * 2.0 + 0.12 * sin(atan(q.y, q.x) * 5.0);
	ALBEDO = vec3(0.86, 0.66, 0.46);
	ALPHA = veil * 0.50 * smoothstep(1.0, 0.15, d);
}
