shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "film.gdshaderinc"
// Where the light holds the sea back, the water stands like glass. UV.x from the bed up, UV.y round the light.
uniform float top = -0.1;
uniform float bottom = -4.0;
uniform sampler3D noise3 : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	float a = UV.y * TAU;
	vec2 dir = vec2(cos(a), sin(a));
	float w = 0.07 * sin(a * 7.0 + TIME * 0.9) + 0.05 * sin(a * 17.0 - TIME * 1.3);
	vec2 c = beam_c + dir * beam_r * beam_on * (1.0 + (0.006 * sin(a * 9.0 + TIME) + 0.004 * sin(a * 23.0 - TIME * 1.7 + UV.x * 5.0)) * smoothstep(0.0, 0.6, UV.x));
	wp = vec3(c.x, mix(bottom, top + w, UV.x), c.y);
	wn = normalize(vec3(-dir.x / beam_r.x, 0.0, -dir.y / beam_r.y));
	VERTEX = wp;
	if (beam_on < 0.02) VERTEX.y = -50.0;
}
void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	float h = clamp((wp.y + 2.0) / (top + 2.0), 0.0, 1.0);
	float s = UV.y * 46.0;
	vec3 flow = vec3(s * 0.16, wp.y * 0.30 - TIME * 0.02, TIME * 0.05);
	float a = texture(noise3, flow).r, b = texture(noise3, flow * 2.7 + 0.31).g, c = texture(noise3, flow * 6.1 + 0.7).b;
	vec3 n = normalize(wn + vec3(a - 0.5, (b - 0.5) * 0.7, c - 0.5) * 0.9);
	// net of light: where two ripples cross
	float w1 = texture(noise3, vec3(s * 0.21 + 0.05 * a, wp.y * 0.33, TIME * 0.06)).g, w2 = texture(noise3, vec3(s * 0.17 - 0.06 * b, wp.y * 0.28 + 0.4, 0.5 - TIME * 0.05)).b;
	float net = smoothstep(0.060, 0.0, abs(w1 - 0.5)) * 0.7 + smoothstep(0.055, 0.0, abs(w2 - 0.5)) * 0.6;
	net *= net;
	float face = max(dot(n, v), 0.0), fr = 0.03 + 0.97 * pow(1.0 - face, 4.0);
	vec3 deep = mix(vec3(0.010, 0.038, 0.044), vec3(0.060, 0.190, 0.170), h * h);
	vec3 lit = deep * (1.9 + 1.5 * a) + vec3(0.30, 0.44, 0.28) * net * (0.22 + 0.9 * h) * 0.55;
	lit += GOLD * (0.07 + 0.42 * pow(max(dot(reflect(-v, n), LAMPDIR), 0.0), 9.0)) * (0.4 + 0.6 * h);
	lit += film_low * fr * 1.3;
	// small fish keep swimming in it
	float fa = UV.y * 40.0 + TIME * 0.22;
	vec2 q = vec2(fract(fa) - 0.5, (wp.y + 0.95 - 0.4 * sin(floor(fa) * 2.7)) * 1.7);
	q.y += 0.02 * sin(TIME * 7.0 + floor(fa) * 3.0) * smoothstep(-0.05, 0.2, q.x);
	float fish = smoothstep(0.02, 0.0, length(q * vec2(1.0, 2.9)) - 0.12) + step(abs(q.y), (q.x - 0.09) * 0.55) * step(0.09, q.x) * step(q.x, 0.19);
	lit = mix(lit, mix(vec3(0.05, 0.075, 0.07), vec3(0.85, 0.62, 0.30), smoothstep(-0.05, 0.05, q.y + 0.02)), clamp(fish, 0.0, 1.0) * step(0.55, fract(sin(floor(fa) * 12.9) * 437.5)) * 0.85);
	float lip = smoothstep(0.93, 0.995, UV.x + (c - 0.5) * 0.05);
	lit = mix(lit, vec3(1.15, 0.92, 0.62) * (0.5 + 0.9 * b), lip * 0.85);
	lit = mix(lit, lit * vec3(1.5, 1.05, 0.85) + vec3(0.05, 0.04, 0.03), dawn * 0.6);
	ALBEDO = grade(lit, SCREEN_UV, FRAGCOORD.xy, TIME);
}
