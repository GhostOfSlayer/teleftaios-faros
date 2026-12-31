// Where the light falls. Every shader and scripts/beam.gd agree on this ellipse.
global uniform vec2 beam_c;
global uniform vec2 beam_r;
global uniform float beam_on;
global uniform float beam_aim;     // last night: a pale ring where the light would fall
global uniform float dawn;
global uniform vec3 lamp_pos;

float beam_d(vec3 wp, float t) {
	float d = length((wp.xz - beam_c) / max(beam_r * beam_on, vec2(0.001)));
	return d + 0.012 * sin(wp.x * 5.1 + wp.y * 6.3 + t * 1.3) + 0.012 * sin(wp.z * 6.7 - wp.y * 4.1 - t * 0.9);
}

// for those who cannot make out the soft edge: x a thick pale line, y the black on both sides of it
vec2 strong_edge(vec3 wp) {
	float d = length((wp.xz - beam_c) / max(beam_r * beam_on, vec2(0.001)));
	float a = abs(d - 1.0) * step(0.02, beam_on);
	float ring = abs(length((wp.xz - beam_c) / beam_r) - 1.0);
	float shown = step(0.02, beam_on);
	return vec2(max(shown * (1.0 - smoothstep(0.022, 0.030, a)), step(0.05, beam_aim) * (1.0 - smoothstep(0.022, 0.030, ring))),
		max(shown * (1.0 - smoothstep(0.052, 0.062, a)), step(0.05, beam_aim) * (1.0 - smoothstep(0.052, 0.062, ring))));
}

// last night, before the lamp burns: how clearly one can make out what used to stand there
float aim_ghost(vec3 wp) {
	float d = length((wp.xz - beam_c) / beam_r);
	return beam_aim * mix(0.30, 1.0, 1.0 - smoothstep(0.9, 1.7, d));
}

float aim_ring(vec3 wp, float t) {
	float d = length((wp.xz - beam_c) / beam_r) + 0.008 * sin(wp.x * 5.1 + t * 1.3) + 0.008 * sin(wp.z * 6.7 - t * 0.9);
	return beam_aim * (exp(-pow((d - 1.0) * 30.0, 2.0)) + 0.10 * (1.0 - smoothstep(0.6, 1.0, d))) * (0.8 + 0.2 * sin(t * 2.0));
}
