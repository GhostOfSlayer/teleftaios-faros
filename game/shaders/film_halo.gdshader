shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
#include "film.gdshaderinc"
// The lamp itself burns into the eye: a warm haze round the lantern.
void vertex() {
	vec3 to = normalize(CAMERA_POSITION_WORLD - lamp_pos);
	vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), to));
	VERTEX = lamp_pos + to * 1.3 + (x * VERTEX.x + cross(to, x) * VERTEX.y);
}
void fragment() {
	float r = length(UV - 0.5) * 2.0, D = r * 7.0;
	vec3 c = vec3(1.0, 0.72, 0.42) * (0.085 / (D * D + 0.16) + 0.030 / (D * 0.6 + 0.25)) * smoothstep(1.0, 0.25, r) * smoothstep(0.0, 0.5, beam_on) * (1.0 - dawn);
	ALBEDO = grade_air(c, FRAGCOORD.xy, TIME);
}
