shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled;
#include "beam.gdshaderinc"
varying vec3 wp;

float wave(vec2 p, float t) {
	return 0.10 * sin(p.x * 0.55 + t * 0.7) + 0.08 * sin(p.y * 0.9 - t * 0.9 + p.x * 0.3) + 0.05 * sin(p.x * 1.7 + p.y * 1.3 + t * 1.4);
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wp.y += wave(wp.xz, TIME);
	VERTEX.y += wave(wp.xz, TIME);
}
void fragment() {
	vec3 n = normalize(cross(dFdy(wp), dFdx(wp)));
	if (n.y < 0.0) n = -n;
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 r = reflect(-v, n);
	float fres = pow(1.0 - max(dot(n, v), 0.0), 3.0);
	vec3 deep = mix(vec3(0.006, 0.030, 0.070), vec3(0.035, 0.13, 0.20), dawn);
	vec3 skyc = mix(vec3(0.030, 0.085, 0.18), vec3(0.75, 0.42, 0.30), dawn);
	vec3 col = mix(deep, skyc, clamp(fres * 0.9 + 0.12 + n.x * 0.5, 0.0, 1.0));
	vec3 moon = normalize(vec3(0.42, 0.066, -1.0));
	vec3 sun = normalize(vec3(0.55, 0.05, -1.0));
	col += vec3(0.75, 0.85, 1.0) * pow(max(dot(r, moon), 0.0), 190.0) * 0.8 * (1.0 - dawn);
	col += vec3(1.3, 0.70, 0.30) * pow(max(dot(r, sun), 0.0), 40.0) * dawn;
	float a = atan(-(wp.z + 1.6) / 7.4, (wp.x - 2.6) / 13.2);
	float shore = length(vec2((wp.x - 2.6) / 13.2, (wp.z + 1.6) / 7.4)) / (1.0 + 0.06 * sin(3.0 * a + 1.0) + 0.045 * sin(7.0 * a + 0.5) + 0.02 * sin(13.0 * a));
	float foam = smoothstep(0.035, 0.0, abs(shore - 1.0 - 0.018 * sin(TIME * 0.8 + a * 9.0)));
	col += vec3(0.22, 0.30, 0.38) * foam * (1.0 + dawn);
	float d = beam_d(wp, TIME);
	col += (1.0 - smoothstep(0.75, 1.05, d)) * vec3(0.55, 0.36, 0.14) * (0.35 + 0.9 * clamp(n.z * 2.0 + n.x + 0.4, 0.0, 1.0)) * step(0.02, beam_on);
	float dist = length(wp.xz - CAMERA_POSITION_WORLD.xz);
	vec3 hor = mix(vec3(0.050, 0.125, 0.235), vec3(0.95, 0.52, 0.30), dawn);
	ALBEDO = mix(col, hor, smoothstep(25.0, 105.0, dist) * 0.85);
}
