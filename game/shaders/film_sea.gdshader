shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
#include "film.gdshaderinc"
// The sea of the film: long swell, the moon's road on it, foam where it meets the rock.
uniform sampler2D shore : filter_linear, repeat_disable;            // how deep it is round the island
uniform vec4 shore_at = vec4(-15.0, -12.5, 35.0, 24.5);           // the part of the sea that picture covers
uniform int level = 0;             // 0 plain sea, 1 the high sea with a hole in it, 2 the low sea inside the hole
uniform float sea_y = -0.85;
uniform sampler3D noise3 : filter_linear_mipmap, repeat_enable;
uniform bool fine = true;
uniform int homes_n = 0;           // the lamps of the houses, in the last picture
uniform vec4 homes[6];
uniform bool plain_edge = false;
varying vec3 wp;
varying vec3 wn;
varying float deep;
float depth_at(vec2 p) {
	vec2 u = (p - shore_at.xy) / shore_at.zw;
	float e = max(max(-u.x, u.x - 1.0) * shore_at.z, max(-u.y, u.y - 1.0) * shore_at.w);
	return texture(shore, clamp(u, vec2(0.0), vec2(1.0))).r * 5.0 - 1.0 + max(e, 0.0) * 0.6;
}
void vertex() {
	vec2 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	deep = depth_at(p);
	float k = smoothstep(-0.2, 2.5, deep) * 0.85 + 0.15, h = 0.0, r = length(p - CAMERA_POSITION_WORLD.xz);
	vec2 g = vec2(0.0);
	for (int i = 0; i < 6; i++) {
		float f = float(i), a = 0.55 + 1.25 * sin(f * 2.4), w = 0.42 * pow(1.52, f), am = 0.085 * pow(0.66, f) * smoothstep(260.0 / w, 20.0 / w, r * 0.35);
		vec2 d = vec2(cos(a), sin(a));
		float ph = dot(d, p) * w + TIME * sqrt(9.8 * w) * 0.75 + f * 1.7;
		h += am * (sin(ph) + 0.25 * sin(2.0 * ph + 1.0));
		g += d * w * am * (cos(ph) + 0.5 * cos(2.0 * ph + 1.0));
	}
	VERTEX.y += h * k;
	wp = vec3(p.x, MODEL_MATRIX[3].y + h * k, p.y);
	wn = normalize(vec3(-g.x * k, 1.0, -g.y * k));
}
float ggx(vec3 n, vec3 v, vec3 l, float r, float f0) {
	vec3 h = normalize(v + l);
	float a = r * r, nh = max(dot(n, h), 0.0), nv = max(dot(n, v), 0.02), nl = max(dot(n, l), 0.0), lh = max(dot(l, h), 0.0);
	float d = a * a / (PI * pow(nh * nh * (a * a - 1.0) + 1.0, 2.0)), k = (r + 1.0) * (r + 1.0) / 8.0;
	return d / ((nv * (1.0 - k) + k) * (nl * (1.0 - k) + k)) * 0.25 * (f0 + (1.0 - f0) * pow(1.0 - lh, 5.0)) * nl;
}
void fragment() {
	vec3 v = CAMERA_POSITION_WORLD - wp;
	float cd = length(v), fa = 1.0 / (1.0 + cd * 0.028);
	v /= cd;
	vec3 a = texture(noise3, vec3(wp.xz * 0.09, TIME * 0.035)).rgb - 0.5, b = texture(noise3, vec3(wp.zx * 0.33 + TIME * 0.02, TIME * 0.07)).rgb - 0.5;
	vec3 n = normalize(wn) + vec3(a.r, 0.0, a.g) * 0.42 * (0.35 + 0.65 * fa) + vec3(b.r, 0.0, b.g) * 0.50 * fa;
	if (fine) { vec3 c = texture(noise3, vec3(wp.xz * 1.1 - TIME * 0.05, TIME * 0.12)).rgb - 0.5; n += vec3(c.r, 0.0, c.g) * 0.34 * fa * fa; }
	n = normalize(n);
	float fr = (0.02 + 0.98 * pow(1.0 - max(dot(n, v), 0.0), 5.0)) * mix(0.62, 1.0, fa);
	vec3 r = reflect(-v, n);
	r = normalize(vec3(r.x, abs(r.y) + 0.02, r.z));
	float rough = mix(0.30, 0.20, fa);
	float d = beam_d(wp, TIME);
	if (level == 1 && d < 1.0 || level == 2 && d >= 1.0) discard;
	float in_ = (1.0 - smoothstep(0.94, 1.0, d)) * step(0.02, beam_on) * (1.0 - dawn);
	vec3 body = mix(vec3(0.055, 0.115, 0.105), vec3(0.07, 0.17, 0.15), smoothstep(1.6, 0.0, deep));
	vec3 col = sky_night(r) * fr * 1.1 + body * (vec3(0.020, 0.030, 0.036) + MOONLIGHT * 0.07) * (1.0 + 1.8 * smoothstep(0.15, 0.75, v.y) * (0.5 + 1.7 * max(dot(n, MOON), 0.0)) * (1.0 + 1.4 * a.r + 1.7 * b.g));      // looked at from above, it is not a mirror but deep water
	col += MOONLIGHT * ggx(n, v, normalize(vec3(-0.20, 0.33, -0.90)), rough * 0.95, 0.02) * 0.55;
	col *= 1.85 * mix(1.0, night_eye(), 0.8);
	vec3 tolamp = normalize(lamp_pos - wp);
	float l2 = dot(lamp_pos - wp, lamp_pos - wp);
	col += GOLD * beam_on * ggx(n, v, tolamp, 0.24, 0.02) * min(60.0 / l2, 1.5) * (level == 0 ? 2.8 : 1.3) * (1.0 - dawn);      // the lamp on the water below it
	if (in_ > 0.0) {          // in the beam one sees into it: green glass, a net of light, sparks on the ripples
		float s1 = texture(noise3, vec3(wp.xz * 0.34, TIME * 0.06)).g, s2 = texture(noise3, vec3(wp.zx * 0.47 + 0.3, 0.5 - TIME * 0.05)).b;
		float net = smoothstep(0.075, 0.0, abs(s1 - 0.5)) * 0.6 + smoothstep(0.065, 0.0, abs(s2 - 0.5)) * 0.6;
		float face = max(dot(n, LAMPDIR), 0.0), spark = pow(max(dot(normalize(v + LAMPDIR), normalize(n + vec3(b.g, 0.0, b.r) * 0.9)), 0.0), 60.0);
		vec3 glass = mix(vec3(0.018, 0.085, 0.078), vec3(0.10, 0.21, 0.145), smoothstep(1.6, 0.0, deep)) * (0.45 + 1.5 * face * face) * (0.75 + 1.1 * net * net);
		col *= 1.0 - 0.6 * in_;
		col += in_ * beam_ring(d) * (glass * vec3(1.45, 0.92, 0.85) * 1.2 + GOLD * (ggx(n, v, LAMPDIR, rough * 1.3, 0.02) * 5.0 + spark * 0.9 + 0.05 * fr));
	}
	for (int i = 0; i < homes_n; i++) {
		vec3 to = homes[i].xyz - wp;
		float far2 = dot(to, to);
		col += vec3(1.0, 0.56, 0.22) * homes[i].w * (ggx(n, v, to / sqrt(far2), 0.22, 0.02) * 9.0 + 0.10 * max(n.y, 0.0)) / (far2 * 0.35 + 1.0) * (1.0 - 0.8 * dawn);
	}
	if (dawn > 0.0) {
		vec3 s = normalize(vec3(0.50, 0.12, -0.86));
		vec3 day = sky_day(r) * (fr * 0.95 + 0.045) + vec3(0.022, 0.085, 0.105) * (0.8 + 0.9 * a.r + 0.7 * b.g) + vec3(1.0, 0.56, 0.24) * ggx(n, v, s, 0.26, 0.02) * 2.2;
		col = mix(col, day, dawn);
	}
	// foam: lace that the swell pulls apart
	float e = deep + (wp.y - sea_y) * 1.4;
	vec2 drift = vec2(sin(TIME * 0.31), cos(TIME * 0.27)) * 0.05;
	float w1 = texture(noise3, vec3(wp.xz * 0.55 + drift, TIME * 0.05)).g, w2 = texture(noise3, vec3(wp.xz * 0.95 - drift, TIME * 0.09)).b, w3 = texture(noise3, vec3(wp.xz * 2.7, TIME * 0.10)).g;
	float q = w1 * 0.55 + w2 * 0.45, lace = smoothstep(0.040, 0.0, abs(q - 0.5)) * 0.8 + smoothstep(0.050, 0.0, abs(w2 * 0.6 + w3 * 0.4 - 0.47)) * 0.55;
	float swell = 0.5 + 0.5 * sin(TIME * 1.25 - e * 3.1 + a.r * 9.0);
	float near = smoothstep(0.85, -0.05, e - 0.20 * swell + (w1 - 0.5) * 1.6);
	float foam = near * (0.16 + 0.75 * lace + 0.55 * smoothstep(0.55, 0.0, e - 0.12 * swell + (w2 - 0.5) * 1.4) * smoothstep(0.38, 0.62, w3 * 0.5 + w2 * 0.5));
	foam = max(foam, smoothstep(0.34, 0.0, abs(e - 1.0 - 0.5 * swell + (w1 - 0.5) * 0.8)) * lace * 0.45) * smoothstep(-0.95, -0.6, e);
	if (level == 1) foam = max(foam, (0.55 + 0.6 * lace) * smoothstep(1.10, 1.0, d) * step(0.02, beam_on));
	vec3 white = vec3(0.70, 0.74, 0.74) * mix((MOONLIGHT * 0.10 + vec3(0.030, 0.043, 0.052)) * 1.85, vec3(1.15, 0.78, 0.55), dawn) + vec3(0.70, 0.66, 0.55) * GOLD * 1.9 * in_;
	col = mix(col, white, clamp(foam, 0.0, 1.0) * 0.80);
	// distance, and banks of mist on the water
	float m = max(dot(-v, normalize(vec3(-0.66, 0.50, -0.60))), 0.0);
	vec3 far = mix((sky_night(vec3(-v.x, 0.03, -v.z)) * 1.05 + MOONLIGHT * 0.022 * pow(m, 4.0)) * 1.85 * night_eye(), sky_day(vec3(-v.x, 0.02, -v.z)), dawn);
	float bank = smoothstep(0.36, 0.68, texture(noise3, vec3(wp.x * 0.035 + TIME * 0.010, 0.02, wp.z * 0.035)).r * 0.65 + texture(noise3, vec3(wp.x * 0.11 + TIME * 0.016, 0.07, wp.z * 0.11)).g * 0.35);
	float k = 1.0 - exp(-max(cd - 8.0, 0.0) * (0.0046 + 0.017 * bank) * mix(film_air.z, min(film_air.z, 0.7), dawn) * 0.62);
	col = mix(col, far, clamp(k, 0.0, 1.0) * (1.0 - 0.6 * in_));
	float rim = exp(-pow((d - 1.0) * 60.0, 2.0)) * step(0.02, beam_on) * (1.0 - dawn);
	col += GOLD * rim * 0.35;
	vec3 o = grade(col, SCREEN_UV, FRAGCOORD.xy, TIME);
	if (plain_edge) { vec2 q = strong_edge(wp); o = mix(mix(o, vec3(0.0), q.y), vec3(1.0, 0.97, 0.84), q.x); }
	ALBEDO = o;
}
