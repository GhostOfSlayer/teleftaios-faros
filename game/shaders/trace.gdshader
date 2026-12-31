shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
#include "beam.gdshaderinc"
// What is left of the people, only inside the light: a shadow on a wall, or a footprint on the floor. Never more than that.
uniform int kind = 0;          // 0 a shadow, 1 a footprint
uniform int doing = 0;         // the shadow: 0 stirs the pot, 1 lays the table, 2 folds a sheet
uniform float seen = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

float stick(vec2 p, vec2 a, vec2 b, float r) {
	vec2 u = b - a;
	return length(p - a - u * clamp(dot(p - a, u) / dot(u, u), 0.0, 1.0)) - r;
}
float melt(float a, float b, float k) {
	float h = max(k - abs(a - b), 0.0) / k;
	return min(a, b) - h * h * k * 0.25;
}
float woman(vec2 p, float t) {
	float bend = doing == 1 ? 0.10 + 0.06 * sin(t * 0.7) : 0.03 * sin(t * 0.9);
	p.x -= bend * max(p.y - 0.7, 0.0) + 0.012 * sin(t * 1.1);
	float wide = mix(0.34, 0.13, smoothstep(0.0, 0.98, p.y)) + 0.012 * sin(t * 1.1 + p.y * 5.0);
	float d = max(abs(p.x) - wide, p.y - 1.0);
	d = melt(d, length((p - vec2(0.0, 1.14)) * vec2(1.0, 0.62)) - 0.155, 0.10);
	d = melt(d, length(p - vec2(0.02, 1.50)) - 0.105, 0.09);
	d = melt(d, length(p - vec2(-0.09, 1.55)) - 0.055, 0.05);
	vec2 hand = doing == 0 ? vec2(0.40 + 0.06 * cos(t * 2.0), 0.93 + 0.02 * sin(t * 2.0)) : doing == 1 ? vec2(0.36 + 0.10 * sin(t * 0.7), 0.86) : vec2(0.33 + 0.05 * sin(t * 1.3), 1.02 + 0.12 * sin(t * 0.65));
	vec2 elbow = doing == 2 ? vec2(0.21, 1.06) : vec2(0.20, 1.02);
	d = melt(d, stick(p, vec2(0.10, 1.27), elbow, 0.045), 0.05);
	return melt(d, stick(p, elbow, hand, 0.036), 0.03);
}
void fragment() {
	float inside = 1.0 - smoothstep(0.86, 0.98, beam_d(wp, TIME));
	float a;
	if (kind == 0) {
		float fire = 1.0 + 0.012 * sin(TIME * 9.0) * sin(TIME * 5.3);         // it trembles with the fire
		vec2 p = vec2((UV.x - 0.5) * 1.6, (1.0 - UV.y) * 2.0) * fire;
		a = (1.0 - smoothstep(-0.05, 0.055, woman(p, TIME))) * 0.60 * mix(0.75, 1.0, smoothstep(0.0, 0.5, p.y));
		ALBEDO = vec3(0.075, 0.028, 0.016);
	} else {
		vec2 p = (UV - 0.5) * vec2(1.0, 2.0);
		float sole = min(length((p - vec2(0.0, -0.30)) * vec2(1.35, 1.0)) - 0.34, length((p - vec2(0.02, 0.52)) * vec2(1.0, 0.9)) - 0.22);
		a = (1.0 - smoothstep(-0.10, 0.08, sole)) * 0.42;
		ALBEDO = vec3(0.95, 0.72, 0.42);
	}
	ALPHA = a * seen * inside * (1.0 - dawn);
}
