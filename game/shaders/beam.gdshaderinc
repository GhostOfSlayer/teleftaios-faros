// Where the light falls. Every shader and scripts/beam.gd agree on this ellipse.
global uniform vec2 beam_c;
global uniform vec2 beam_r;
global uniform float beam_on;
global uniform float dawn;
global uniform vec3 lamp_pos;

float beam_d(vec3 wp, float t) {
	float d = length((wp.xz - beam_c) / max(beam_r * beam_on, vec2(0.001)));
	return d + 0.012 * sin(wp.x * 5.1 + wp.y * 6.3 + t * 1.3) + 0.012 * sin(wp.z * 6.7 - wp.y * 4.1 - t * 0.9);
}
