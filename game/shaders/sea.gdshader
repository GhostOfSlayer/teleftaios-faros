shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled;
#include "beam.gdshaderinc"
varying vec3 wp;
uniform vec4 shore = vec4(2.6, -1.6, 13.2, 7.4);   // centre and radii of the island
uniform int isle_n = 0;                            // square rocks: centre and half size
uniform vec4 isles[6];
uniform int level = 0;                             // 0 plain sea, 1 the high sea with a hole in it, 2 the low sea inside the hole
uniform float calm = 1.0;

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
	vec3 deep = mix(vec3(0.006, 0.034, 0.050), vec3(0.035, 0.13, 0.20), dawn);
	vec3 skyc = mix(vec3(0.040, 0.095, 0.150), vec3(0.75, 0.42, 0.30), dawn);
	vec3 col = mix(deep, skyc, clamp(fres * 0.9 + 0.12 + n.x * 0.5, 0.0, 1.0));
	vec3 moon = normalize(vec3(0.42, 0.066, -1.0));
	vec3 sun = normalize(vec3(0.55, 0.05, -1.0));
	col += vec3(1.0, 0.92, 0.76) * pow(max(dot(r, moon), 0.0), 150.0) * 0.75 * (1.0 - dawn);
	col += vec3(1.3, 0.70, 0.30) * pow(max(dot(r, sun), 0.0), 40.0) * dawn;
	float a = atan(-(wp.z - shore.y) / shore.w, (wp.x - shore.x) / shore.z);
	float coast = length((wp.xz - shore.xy) / shore.zw) / (1.0 + 0.06 * sin(3.0 * a + 1.0) + 0.045 * sin(7.0 * a + 0.5) + 0.02 * sin(13.0 * a));
	float foam = smoothstep(0.035, 0.0, abs(coast - 1.0 - 0.018 * sin(TIME * 0.8 + a * 9.0)));
	for (int i = 0; i < isle_n; i++) {
		float q = length(max(abs(wp.xz - isles[i].xy) - isles[i].zw, vec2(0.0)));
		foam = max(foam, smoothstep(0.16, 0.0, abs(q - 0.42 - 0.12 * sin(TIME * 0.8 + wp.x * 1.7 + wp.z * 2.3))) * step(0.01, q));
	}
	if (level == 1) foam = max(foam, 1.6 * smoothstep(1.09, 1.0, d) * step(0.02, beam_on));
	col += vec3(0.22, 0.30, 0.38) * foam * (1.0 + dawn);
	if (level < 1) col += (1.0 - smoothstep(0.75, 1.05, d)) * vec3(0.55, 0.36, 0.14) * (0.35 + 0.9 * clamp(n.z * 2.0 + n.x + 0.4, 0.0, 1.0)) * step(0.02, beam_on);
	if (level == 2) col = col * 0.7 + vec3(0.10, 0.16, 0.12);
	col += vec3(0.45, 0.62, 1.0) * aim_ring(wp, TIME) * 0.7;
	float dist = length(wp.xz - CAMERA_POSITION_WORLD.xz);
	vec3 hor = mix(vec3(0.090, 0.140, 0.225), vec3(0.95, 0.52, 0.30), dawn);
	ALBEDO = mix(col, hor, smoothstep(25.0, 105.0, dist) * 0.85);
}
