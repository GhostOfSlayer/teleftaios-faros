shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "beam.gdshaderinc"
// where the light holds the sea back, it stands like a wall. UV.x from the bed up, UV.y round the light
uniform float top = -0.1;
uniform float bottom = -4.0;
varying vec3 wp;
void vertex() {
	float a = UV.y * TAU;
	vec2 c = beam_c + vec2(cos(a), sin(a)) * beam_r * beam_on * (1.0 + 0.015 * sin(a * 9.0 + TIME) * UV.x);
	float w = 0.10 * sin(c.x * 0.55 + TIME * 0.7) + 0.08 * sin(c.y * 0.9 - TIME * 0.9 + c.x * 0.3);
	wp = vec3(c.x, mix(bottom, top + w, UV.x), c.y);
	VERTEX = wp;
	if (beam_on < 0.02) VERTEX.y = -50.0;
}
void fragment() {
	float h = clamp((wp.y + 1.7) / 1.6, 0.0, 1.0);
	float s = wp.x + wp.z * 0.8;
	float run = sin(s * 5.0 + sin(wp.y * 3.0 + TIME * 0.7) * 1.4) * sin(s * 2.3 - TIME * 0.5 + wp.y * 1.7);
	float web = pow(1.0 - abs(sin(s * 3.1 + 1.6 * sin(wp.y * 2.6 + TIME * 0.6)) * cos(wp.y * 4.2 - TIME * 0.4 + sin(s * 2.0))), 7.0);
	vec3 col = mix(vec3(0.010, 0.075, 0.105), vec3(0.055, 0.30, 0.33), h * h) + 0.035 * run * vec3(0.4, 1.0, 1.0);
	col += web * vec3(0.30, 0.42, 0.26) * (0.25 + 0.75 * h) * 0.55;
	// small fish keep swimming in it
	float a = UV.y * 40.0 + TIME * 0.22;
	vec2 q = vec2(fract(a) - 0.5, (wp.y + 0.95 - 0.4 * sin(floor(a) * 2.7)) * 1.7);
	float fish = smoothstep(0.02, 0.0, length(q * vec2(1.0, 2.6)) - 0.13) + step(abs(q.y), (q.x - 0.10) * 0.6) * step(0.10, q.x) * step(q.x, 0.21);
	col = mix(col, vec3(0.75, 0.62, 0.36), clamp(fish, 0.0, 1.0) * step(0.55, fract(sin(floor(a) * 12.9) * 437.5)) * 0.75);
	col += vec3(0.75, 0.85, 0.80) * smoothstep(0.90, 0.985, UV.x + 0.012 * sin(s * 7.0 + TIME));
	ALBEDO = mix(col, col * vec3(1.6, 1.0, 0.8), dawn * 0.4);
}
