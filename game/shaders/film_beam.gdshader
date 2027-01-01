shader_type spatial;
render_mode unshaded, blend_mix, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled;
#include "film.gdshaderinc"
// The light in the air, as in the film: every ray of the eye is followed through the beam, denser near the lamp.
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler3D noise3 : filter_linear_mipmap, repeat_enable;
uniform int steps = 14;
uniform float ground = 0.0;
varying vec3 wp;
void vertex() {
	float a = UV.y * TAU;
	vec3 end = vec3(beam_c.x + cos(a) * beam_r.x * beam_on * 1.06, ground - 0.4, beam_c.y + sin(a) * beam_r.y * beam_on * 1.06);
	end = lamp_pos + (end - lamp_pos) * 1.03;
	wp = mix(lamp_pos + (end - lamp_pos) * 0.012, end, UV.x);
	VERTEX = wp;
}
float air(vec3 p) {              // how much light passes here: straight lines from the lamp to the ellipse on the ground
	float k = (lamp_pos.y - p.y) / (lamp_pos.y - 0.7);
	if (k < 0.012) return 0.0;
	vec2 g = lamp_pos.xz + (p.xz - lamp_pos.xz) / k;
	float r = length((g - beam_c) / max(beam_r * beam_on, vec2(0.001)));
	return smoothstep(1.02, 0.80, r) * (0.34 + 0.85 * pow(max(1.0 - r * r, 0.0), 1.3));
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
	float sum = 0.0;
	for (int i = 0; i < steps; i++) {
		float t = dl + D * tan(mix(a0, a1, (float(i) + j) / float(steps)));
		vec3 p = ro + rd * t;
		float b = air(p);
		if (b <= 0.0 || t < 0.1) continue;
		vec3 d = p - lamp_pos;
		float r2 = dot(d, d);
		vec3 l = d / sqrt(r2);
		vec3 w = vec3(TIME * 0.05, -TIME * 0.012, TIME * 0.02);
		float n = texture(noise3, p * vec3(0.045, 0.06, 0.045) * 1.6 + w * 0.25 + 0.37).r * 0.5 + texture(noise3, p * vec3(0.15, 0.20, 0.15) * 1.6 + w).g * 0.5;
		float dn = 0.40 + 2.6 * smoothstep(0.40, 0.70, n) * n;
		float rib = 0.72 + 0.56 * texture(noise3, vec3(atan(l.z, l.x) * 3.1, l.y * 1.3, 0.37)).g;
		float ct = dot(l, -rd);
		float ph = 0.44 + 0.121 / pow(1.3 - 1.1 * ct, 1.5);
		sum += b * rib * dn * ph * pow(150.0 / max(r2, 1.2), 0.8) * (a1 - a0) * (D * D + (t - dl) * (t - dl)) / D;
	}
	vec3 s = GOLD * vec3(1.0, 0.97, 0.9) * sum / float(steps) * 0.0125 * 3.1 * smoothstep(0.0, 0.5, beam_on) * (1.0 - dawn);
	s = grade(s, SCREEN_UV, FRAGCOORD.xy, TIME);
	float a = clamp(max(s.r, max(s.g, s.b)), 0.0001, 0.95);
	ALBEDO = s / a;
	ALPHA = a;
}
