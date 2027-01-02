shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
#include "film.gdshaderinc"
// What moves by itself: the keeper, the cat, the wheels. COLOR: its colour and how open it is to the sky.
uniform vec4 lantern = vec4(0.0, -99.0, 0.0, 0.0);
uniform vec4 rooms[2];      // the houses: from x z to x z
uniform float floor_y = 1.4;
uniform vec3 lamps[4];      // what burns in them
uniform float kindled = 0.0;                           // are its lamps lit?
uniform float lamp = 0.0;
uniform bool glass = false;
uniform bool plain_edge = false;
uniform float shine = 0.0;                             // the wheels: worn wood that is found in the dark
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec3 n = normalize(wn);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 alb = COLOR.rgb * COLOR.rgb;
	float ao = COLOR.a;
	float d = beam_d(wp, TIME);
	float in_ = 1.0 - smoothstep(0.95, 1.0, d);
	float home = 0.0;
	for (int i = 0; i < 2; i++) home = max(home, smoothstep(0.0, 0.25, min(min(wp.x - rooms[i].x, rooms[i].z - wp.x), min(wp.z - rooms[i].y, rooms[i].w - wp.z))) * step(floor_y, wp.y));
	float wrap = dot(n, MOON) * 0.5 + 0.5;
	float edge = pow(1.0 - max(dot(n, v), 0.0), 3.0);
	vec3 e = alb * (MOONLIGHT * (max(dot(n, MOON), 0.0) * 0.75 + 0.10 * wrap) + sky_night(normalize(vec3(n.x, max(n.y, 0.05) + 0.3, n.z))) * 1.15 * ao) * 1.85;
	e += MOONLIGHT * edge * max(dot(n, MOON) + 0.35, 0.0) * 0.10 * ao;
	vec3 l = lantern.xyz - wp;
	float r2 = dot(l, l);
	e += alb * vec3(1.0, 0.60, 0.29) * lantern.w * (max(dot(n, normalize(l)), 0.0) * 0.8 + 0.2) * 1.15 / (r2 + 0.14);
	e += alb * vec3(1.0, 0.66, 0.34) * shine * (0.55 + 0.45 * n.z) * (0.4 + 0.6 * ao);
	vec3 key = alb * (GOLD * 2.75 * beam_ring(d) * max(dot(n, LAMPDIR), 0.0) + vec3(0.34, 0.25, 0.155) * (0.6 + 0.4 * n.y) * ao);
	key += GOLD * edge * max(dot(n, LAMPDIR) + 0.2, 0.0) * 0.35;
	float near = 0.0;
	for (int i = 0; i < 4; i++) { vec3 q = lamps[i] - wp; near += (max(dot(n, normalize(q)), 0.0) * 0.8 + 0.2) * (i == 1 ? 3.0 : 5.2) / (dot(q, q) + 0.6); }
	vec3 warm = alb * vec3(1.0, 0.56, 0.23) * kindled * (near + 0.34 * ao);
	e = mix(e, mix(key, key * 0.10 + warm, home), in_);
	vec3 morning = alb * (sky_day(normalize(n + vec3(0.0, 0.25, 0.0))) * 0.9 * ao + vec3(1.0, 0.56, 0.26) * 2.2 * max(dot(n, normalize(vec3(0.60, 0.26, -0.42))), 0.0));
	morning += vec3(1.0, 0.60, 0.30) * edge * 0.5 * max(dot(n, normalize(vec3(0.60, 0.26, -0.42))) + 0.1, 0.0);
	e = mix(e, morning, smoothstep(0.25, 1.0, dawn));
	if (glass) { float f = max(dot(n, v), 0.0); e = vec3(0.03, 0.035, 0.04) + vec3(1.0, 0.80, 0.50) * lamp * (2.0 + 9.0 * f * f); }
	else if (ao > 0.995) e = alb * vec3(1.0, 0.72, 0.42) * 5.0;      // the flame in his lantern
	ALBEDO = grade(e, SCREEN_UV, FRAGCOORD.xy, TIME);
}
