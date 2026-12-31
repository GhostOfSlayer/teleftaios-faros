shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled;
#include "beam.gdshaderinc"
varying vec3 wp;
uniform vec4 shore = vec4(2.6, -1.6, 13.2, 7.4);   // centre and radii of the island
uniform int isle_n = 0;                            // square rocks: centre and half size
uniform vec4 isles[6];
uniform int level = 0;                             // 0 plain sea, 1 the high sea with a hole in it, 2 the low sea inside the hole
uniform float calm = 1.0;
uniform bool plain_edge = false;    // see strong_edge
uniform vec3 deep_night = vec3(0.013, 0.046, 0.068);
uniform vec3 deep_day = vec3(0.035, 0.13, 0.20);
uniform vec3 low = vec3(0.055, 0.135, 0.250);        // the sky it mirrors, see sky.gdshader
uniform vec3 day_low = vec3(1.0, 0.55, 0.30);
uniform vec3 moon_dir = vec3(0.42, 0.066, -1.0);
uniform vec3 moon_tint = vec3(1.0, 0.92, 0.76);
uniform float moon_path = 0.75;
uniform vec3 sun_dir = vec3(0.55, 0.05, -1.0);
uniform vec3 sun_tint = vec3(1.2, 0.75, 0.35);
uniform float haze = 0.05;
uniform bool fine = true;                          // the gleam and the banks of mist, left out when the machine is slow
uniform vec3 haze_tint = vec3(0.45, 0.60, 0.80);

float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y);
}
// The sea at a shore, m metres away from it: a line that comes in, breaks, runs up and slips back.
float surf(float m, float along, float t) {
	float lace = soft(vec2(along * 2.1, m * 3.0 - t * 0.5));
	float foam = 0.0;
	for (int i = 0; i < 2; i++) {
		float k = fract(t * 0.105 + float(i) * 0.5 + 0.10 * sin(along * 0.35 + float(i) * 2.0));
		float at = 2.3 * pow(1.0 - k, 1.4) - 0.10;                      // it slows down as it arrives
		float strong = smoothstep(0.10, 0.62, k) * (1.0 - smoothstep(0.86, 1.0, k));
		float wide = mix(0.05, 0.34, smoothstep(0.35, 0.95, k));
		strong *= smoothstep(0.28, 0.62, soft(vec2(along * 0.55 + float(i) * 7.0 + floor(t * 0.105 + float(i) * 0.5) * 3.0, 1.5)));      // it does not break everywhere at once
		float x = m - at;
		foam += strong * (smoothstep(-0.05, 0.02, x) * (1.0 - smoothstep(0.0, wide, x)) * (0.45 + 0.75 * lace) + 0.30 * lace * smoothstep(-0.02, 0.0, x) * (1.0 - smoothstep(0.0, 0.07, x)));
	}
	float edge = smoothstep(0.20, 0.02, abs(m - 0.05 - 0.05 * sin(t * 0.8 + along * 1.3))) * (0.35 + 0.35 * lace);
	return min(foam + edge, 1.3);
}

float wave(vec2 p, float t) {
	return 0.10 * sin(p.x * 0.55 + t * 0.7) + 0.08 * sin(p.y * 0.9 - t * 0.9 + p.x * 0.3) + 0.05 * sin(p.x * 1.7 + p.y * 1.3 + t * 1.4);
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wp.y += wave(wp.xz, TIME) * calm;
	VERTEX.y += wave(wp.xz, TIME) * calm;
}
void fragment() {
	float d = beam_d(wp, TIME);
	if (level == 1 && d < 1.0) discard;
	if (level == 2 && d >= 1.0) discard;
	vec3 n = normalize(cross(dFdy(wp), dFdx(wp)));
	if (n.y < 0.0) n = -n;
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 r = reflect(-v, n);
	float fres = pow(1.0 - max(dot(n, v), 0.0), 3.0);
	vec3 deep = mix(deep_night, deep_day, dawn);
	vec3 skyc = mix(low * 0.68, day_low * 0.78, dawn);
	vec3 col = mix(deep, skyc, clamp(fres * 0.9 + 0.12 + n.x * 0.5, 0.0, 1.0));
	col += moon_tint * pow(max(dot(r, normalize(moon_dir)), 0.0), 150.0) * moon_path * (1.0 - dawn);
	col += sun_tint * pow(max(dot(r, normalize(sun_dir)), 0.0), 40.0) * dawn;
	float gleam = !fine ? 0.0 : soft(wp.xz * vec2(0.9, 4.2) + vec2(TIME * 0.25, -TIME * 0.12)) * soft(wp.xz * vec2(2.6, 9.0) - vec2(TIME * 0.4, 0.0));
	col += (low * 0.9 + 0.01) * smoothstep(0.42, 0.72, gleam) * mix(0.34, 0.25, dawn);
	float a = atan(-(wp.z - shore.y) / shore.w, (wp.x - shore.x) / shore.z);
	float coast = length((wp.xz - shore.xy) / shore.zw) / (1.0 + 0.06 * sin(3.0 * a + 1.0) + 0.045 * sin(7.0 * a + 0.5) + 0.02 * sin(13.0 * a));
	float size = min(shore.z, shore.w);
	float foam = coast < 1.8 && size > 0.1 ? surf((coast - 1.0) * size, a * size, TIME) : 0.0;
	for (int i = 0; i < isle_n; i++) {
		float q = length(max(abs(wp.xz - isles[i].xy) - isles[i].zw, vec2(0.0)));
		if (q > 0.01 && q < 3.2) foam = max(foam, surf(q - 0.38, wp.x + wp.z, TIME + float(i) * 3.7));
	}
	if (level == 1) foam = max(foam, 1.6 * smoothstep(1.09, 1.0, d) * step(0.02, beam_on));
	col += vec3(0.22, 0.29, 0.35) * foam * (1.0 + dawn) * mix(vec3(1.0), sun_tint, dawn * 0.5);
	if (level < 1) col += (1.0 - smoothstep(0.75, 1.05, d)) * vec3(0.55, 0.36, 0.14) * (0.35 + 0.9 * clamp(n.z * 2.0 + n.x + 0.4, 0.0, 1.0)) * step(0.02, beam_on);
	if (level == 2) col = col * 0.7 + vec3(0.10, 0.16, 0.12);
	col += vec3(0.45, 0.62, 1.0) * aim_ring(wp, TIME) * 0.7;
	float dist = length(wp.xz - CAMERA_POSITION_WORLD.xz);
	// mist lies on the water in long banks; the light eats it
	float bank = !fine ? 0.0 : soft(wp.xz * vec2(0.055, 0.13) + vec2(TIME * 0.020, 0.0)) * 0.65 + soft(wp.xz * vec2(0.14, 0.30) - vec2(TIME * 0.012, TIME * 0.008)) * 0.35;
	bank = smoothstep(0.38, 0.80, bank) * haze * 7.0 * smoothstep(1.0, 1.6, d) * (1.0 - 0.6 * dawn);
	if (level != 2) col = mix(col, mix(haze_tint * 0.42, day_low * 0.85, dawn), clamp(bank, 0.0, 0.7));
	vec3 hor = mix(low * vec3(1.5, 1.03, 0.92), day_low * 0.95, dawn);
	ALBEDO = mix(col, hor, smoothstep(25.0, 105.0, dist) * 0.85);
	if (plain_edge && level != 2) {
		vec2 s = strong_edge(wp);
		ALBEDO = mix(mix(ALBEDO, vec3(0.0), s.y), vec3(1.0, 0.97, 0.84), s.x);
	}
}
