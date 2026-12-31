shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
#include "beam.gdshaderinc"
// What is left of the people, only inside the light: a shadow on a wall, or a footprint on the floor. Never more than that.
uniform int kind = 0;          // 0 a shadow, 1 a footprint
uniform int doing = 0;         // 0 stirs the pot, 1 lays the table, 2 folds a sheet, 3 wipes a glass, 4 waters a plant, 5 a child puts up a hand, 6 stands with bowed head, 7 carries a bundle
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
float man(vec2 p, float t) {
	float lean = doing == 4 ? 0.16 : doing == 7 ? 0.10 : 0.02 * sin(t * 0.8);
	p.x -= lean * max(p.y - 0.75, 0.0) + 0.010 * sin(t * 1.0);
	float stride = doing == 7 ? 0.16 * sin(t * 2.6) : 0.0;
	float d = min(stick(p, vec2(-0.07, 0.80), vec2(-0.10 + stride, 0.03), 0.075), stick(p, vec2(0.07, 0.80), vec2(0.10 - stride, 0.03), 0.075));
	d = melt(d, length((p - vec2(0.0, 1.04)) * vec2(1.0, 0.60)) - (doing == 3 ? 0.225 : 0.185), 0.10);
	d = melt(d, length(p - vec2(0.02, 1.52)) - 0.11, 0.07);
	if (doing == 4) {                 // a straw hat, and water that falls
		d = min(d, stick(p, vec2(-0.20, 1.58), vec2(0.23, 1.55), 0.022));
		d = melt(d, stick(p, vec2(-0.04, 1.62), vec2(0.07, 1.61), 0.07), 0.03);
		float tip = 0.03 * sin(t * 0.6);
		d = melt(d, stick(p, vec2(0.10, 1.28), vec2(0.38, 0.98), 0.042), 0.04);
		d = min(d, max(abs(p.x - 0.42) - 0.10, abs(p.y - 0.84 + 0.35 * (p.x - 0.42)) - 0.085));
		d = min(d, stick(p, vec2(0.50, 0.80), vec2(0.70, 0.86 + tip), 0.018));
		float fall = p.x - 0.71 - 0.10 * sqrt(max(0.84 - p.y, 0.0));
		float drop = abs(fract(p.y * 5.0 + t * 2.6) - 0.5);
		if (p.y < 0.84 && p.y > 0.05) d = min(d, abs(fall) - 0.012 + 0.03 * drop);
		return d;
	}
	d = min(d, stick(p, vec2(0.02, 1.60), vec2(0.17, 1.57), 0.025));          // the peak of a cap
	if (doing == 7) {
		d = min(d, length((p - vec2(-0.16, 1.44)) * vec2(0.85, 1.0)) - 0.20);
		return melt(d, stick(p, vec2(0.08, 1.24), vec2(0.02, 1.52), 0.045), 0.04);
	}
	vec2 rag = vec2(0.31 + 0.025 * cos(t * 3.1), 1.13 + 0.035 * sin(t * 3.1));
	d = melt(d, stick(p, vec2(0.13, 1.30), vec2(0.27, 1.00), 0.05), 0.05);
	d = melt(d, stick(p, vec2(0.27, 1.00), rag, 0.038), 0.03);
	return min(d, max(abs(p.x - 0.37) - 0.045, abs(p.y - 1.16) - 0.075));
}
float bowed(vec2 p, float t) {                                                // a shawl over the head, hands together
	float d = max(abs(p.x) - mix(0.31, 0.15, smoothstep(0.0, 1.0, p.y)), p.y - 1.1);
	d = melt(d, length((p - vec2(0.03, 1.14)) * vec2(1.0, 0.62)) - 0.18, 0.10);
	d = melt(d, length((p - vec2(0.09 + 0.012 * sin(t * 0.5), 1.45)) * vec2(1.0, 0.88)) - 0.13, 0.12);
	d = melt(d, stick(p, vec2(0.10, 1.16), vec2(0.27, 1.12), 0.045), 0.05);
	return melt(d, stick(p, vec2(0.27, 1.12), vec2(0.27, 1.24), 0.030), 0.02);
}
float child(vec2 p, float t) {
	float up = smoothstep(-0.2, 0.5, sin(t * 0.55));                          // the hand goes up, and comes down again
	float d = max(abs(p.x) - mix(0.30, 0.10, smoothstep(0.35, 1.15, p.y)), abs(p.y - 0.72) - 0.40);
	d = min(d, min(stick(p, vec2(-0.09, 0.40), vec2(-0.09, 0.03), 0.055), stick(p, vec2(0.09, 0.40), vec2(0.09, 0.03), 0.055)));
	d = melt(d, length(p - vec2(0.0, 1.36 + 0.01 * sin(t * 3.0))) - 0.175, 0.07);
	d = min(d, min(stick(p, vec2(-0.16, 1.36), vec2(-0.27, 1.14), 0.045), stick(p, vec2(0.16, 1.36), vec2(0.27, 1.14 + 0.02 * sin(t * 3.0)), 0.045)));
	return melt(d, stick(p, vec2(0.10, 1.06), mix(vec2(0.30, 0.76), vec2(0.34 + 0.03 * sin(t * 6.0), 1.66), up), 0.042), 0.04);
}
void fragment() {
	float inside = 1.0 - smoothstep(0.86, 0.98, beam_d(wp, TIME));
	float a;
	if (kind == 0) {
		float fire = 1.0 + 0.012 * sin(TIME * 9.0) * sin(TIME * 5.3);         // it trembles with the fire
		vec2 p = vec2((UV.x - 0.5) * 1.6, (1.0 - UV.y) * 2.0) * fire;
		a = (1.0 - smoothstep(-0.05, 0.055, (doing < 3 ? woman(p, TIME) : doing == 5 ? child(p, TIME) : doing == 6 ? bowed(p, TIME) : man(p, TIME)))) * 0.60 * mix(0.75, 1.0, smoothstep(0.0, 0.5, p.y));
		ALBEDO = vec3(0.075, 0.028, 0.016);
	} else {
		vec2 p = (UV - 0.5) * vec2(1.0, 2.0);
		float sole = min(length((p - vec2(0.0, -0.30)) * vec2(1.35, 1.0)) - 0.34, length((p - vec2(0.02, 0.52)) * vec2(1.0, 0.9)) - 0.22);
		a = (1.0 - smoothstep(-0.10, 0.08, sole)) * 0.42;
		ALBEDO = vec3(0.95, 0.72, 0.42);
	}
	ALPHA = a * seen * inside * (1.0 - dawn);
}
