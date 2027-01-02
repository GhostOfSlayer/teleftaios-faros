shader_type spatial;
render_mode unshaded, blend_mix, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled;
#include "film.gdshaderinc"
// The light in the air, as in the film: every ray of the eye is followed through the beam, denser near the lamp.
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler3D noise3 : filter_linear_mipmap, repeat_enable;
global uniform float cutaway;
uniform int steps = 14;
uniform float ground = 0.0;
uniform float strength = 2.7;
varying vec3 wp;
const float TOP = 4.6;            // the light stands over the ground it falls on, as high as a roof
void vertex() {                  // a ball round what is lit, drawn out to the lamp
	vec3 c = vec3(beam_c.x, 2.2, beam_c.y);
	float r = length(vec2(beam_r.y * beam_on, 2.6)) * 1.06;
	vec3 to = lamp_pos - c;
	float far = length(to);
	vec3 n = normalize(VERTEX);
	wp = dot(n, to / far) > r / max(far, r * 1.02) ? lamp_pos + to / far * 0.1 : c + n * r;
	VERTEX = wp;
}
float air(vec3 p) {              // how much light passes here: straight lines from the lamp to what stands in the ellipse
	float fall = lamp_pos.y - p.y;
	if (fall < 0.02) return 0.0;
	vec2 R = max(beam_r * beam_on, vec2(0.001)), a = (lamp_pos.xz - beam_c) / R, b = (p.xz - lamp_pos.xz) / R / fall;
	float s = clamp(-dot(a, b) / max(dot(b, b), 0.00001), lamp_pos.y - TOP, lamp_pos.y - 0.7);
	float r = length(a + b * s);
	float own = s < fall ? length(a + b * fall) : 0.0;        // behind what it falls on it thins out
	return smoothstep(1.06, 0.45, own) * smoothstep(1.03, 0.60, r) * (0.34 + 0.85 * pow(max(1.0 - r * r, 0.0), 1.3));
}
void fragment() {
	vec3 ro = CAMERA_POSITION_WORLD, rd = normalize(wp - ro);
	float z = texture(depth_tex, SCREEN_UV).r;
	vec4 q = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z * 2.0 - 1.0, 1.0);
	float dist = min(length(q.xyz / q.w), length(wp - ro));
	float dl = dot(lamp_pos - ro, rd);
	float D = max(length(lamp_pos - ro - rd * dl), 0.06);
	float a0 = atan(-dl / D), a1 = atan((dist - dl) / D);
	float j = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))) + fract(TIME * 7.0) * 0.618);
	const int FINE = 2;                                   // the shape of the light is cheap and shows its steps, the dust in it is dear and soft
	float sum = 0.0;
	for (int i = 0; i < steps; i++) {
		float some = 0.0, mid = 0.0;
		for (int k = 0; k < FINE; k++) {
			float t = dl + D * tan(mix(a0, a1, (float(i * FINE + k) + j) / float(steps * FINE)));
			if (t < 0.1) continue;
			vec3 p = ro + rd * t;
			float b = air(p);
			if (b <= 0.0) continue;
			vec3 d = p - lamp_pos;
			float r2 = dot(d, d);
			float ph = 0.44 + 0.121 / pow(1.3 + 1.1 * dot(d, rd) / sqrt(r2), 1.5);
			b *= ph * pow(150.0 / max(r2, 2.0), 0.78) * (D * D + (t - dl) * (t - dl));
			some += b;
			mid += b * t;
		}
		if (some <= 0.0) continue;
		vec3 p = ro + rd * mid / some;
		vec3 l = normalize(p - lamp_pos);
		vec3 w = vec3(TIME * 0.05, -TIME * 0.012, TIME * 0.02);
		float n = texture(noise3, p * vec3(0.045, 0.06, 0.045) * 1.6 + w * 0.25 + 0.37).r * 0.5 + texture(noise3, p * vec3(0.15, 0.20, 0.15) * 1.6 + w).g * 0.5;
		float dn = 0.95 + 0.9 * smoothstep(0.34, 0.74, n) * n;
		float rib = 0.86 + 0.28 * texture(noise3, vec3(atan(l.z, l.x) * 3.1, l.y * 1.3, 0.37)).g;
		sum += some / float(FINE) * rib * dn * (a1 - a0) / D;
	}
	vec3 s = vec3(1.0, 0.70, 0.38) * sum / float(steps) * 0.0125 * 3.1 * strength * (1.0 - 0.86 * cutaway) * mix(0.5, 1.0, smoothstep(3.0, 13.0, length(beam_c - lamp_pos.xz))) * smoothstep(0.0, 0.5, beam_on) * (1.0 - dawn);
	s = grade_air(s, FRAGCOORD.xy, TIME);
	float a = clamp(max(s.r, max(s.g, s.b)), 0.0001, 0.95);
	ALBEDO = s / a;
	ALPHA = a;
}
