shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
#include "beam.gdshaderinc"
// UV.x runs from the lamp to the ground, UV.y goes round the beam
varying float along;
varying vec3 wn;
varying vec3 wp;
void vertex() {
	float a = UV.y * TAU;
	vec3 end = vec3(beam_c.x + cos(a) * beam_r.x * beam_on * 0.97, 0.6, beam_c.y + sin(a) * beam_r.y * beam_on * 0.97);
	vec3 axis = normalize(vec3(beam_c.x, 0.6, beam_c.y) - lamp_pos);
	vec3 u = normalize(cross(axis, vec3(0.0, 1.0, 0.0)));
	vec3 start = lamp_pos + (u * cos(a) + cross(u, axis) * sin(a)) * 0.22;
	wp = mix(start, end, UV.x);
	vec3 mid = mix(lamp_pos, vec3(beam_c.x, 0.6, beam_c.y), UV.x);
	vec3 rad = wp - mid;
	wn = normalize(rad - axis * dot(rad, axis));
	along = UV.x;
	VERTEX = wp;
}
void fragment() {
	float f = pow(abs(dot(normalize(wn), normalize(CAMERA_POSITION_WORLD - wp))), 1.7);
	float k = pow(1.0 - along, 1.25) * 0.34 + 0.02 * (1.0 - along);
	k *= 0.88 + 0.07 * sin(wp.x * 1.3 - TIME * 0.6 + wp.y) + 0.05 * sin(wp.x * 3.1 + wp.z * 2.0 + TIME * 0.35);
	ALBEDO = vec3(1.0, 0.72, 0.36) * f * k * smoothstep(0.0, 0.3, beam_on);
}
