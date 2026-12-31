shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
#include "beam.gdshaderinc"
// golden dust that rises where the two times meet
varying float glow;
uniform vec4 raised = vec4(2.6, 99.0, 1.2, 1.5);   // x from, x to, z up to, height of the terrace
uniform float ground = 0.05;
uniform float burst = 0.0;     // while the walls rise, dust is thrown up everywhere
void vertex() {
	float s = float(INSTANCE_ID);
	float r1 = fract(sin(s * 12.9898) * 43758.5453);
	float r2 = fract(sin(s * 78.233) * 24634.6345);
	float t = fract(TIME * (0.05 + 0.07 * r1) + r2);
	float a = r1 * TAU * 7.0 + TIME * 0.04 * (r2 - 0.5);
	float k = 1.0 + (r2 - 0.5) * 0.07;
	vec3 p = vec3(beam_c.x + cos(a) * beam_r.x * beam_on * k, 0.0, beam_c.y + sin(a) * beam_r.y * beam_on * k);
	bool within = INSTANCE_ID % 3 == 0;       // and a few drift about inside, as in any ray of light
	if (within) {
		float q = sqrt(r2) * 0.9;
		p.xz = beam_c + vec2(cos(a), sin(a)) * beam_r * beam_on * q;
	}
	p.y = (p.x > raised.x && p.x < raised.y && p.z < raised.z ? raised.w : ground) + t * 2.4;
	p.x += 0.12 * sin(TIME * 0.8 + s);
	glow = sin(t * PI) * smoothstep(0.1, 0.8, beam_on) * (within ? 0.22 + 1.1 * burst : 0.4 + 0.6 * r2 + 0.6 * burst);
	p.y += burst * t * 1.2;
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	VERTEX = p + (right * VERTEX.x + up * VERTEX.y) * (0.035 + 0.05 * r1);
	MODELVIEW_MATRIX = VIEW_MATRIX;
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(1.0, 0.70, 0.28) * glow * pow(max(1.0 - d, 0.0), 1.6) * 1.8;
}
