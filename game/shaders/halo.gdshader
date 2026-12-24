shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tint = vec3(1.0, 0.7, 0.35);
uniform float power = 1.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	float d = clamp(length(UV - 0.5) * 2.0, 0.0, 1.0);
	ALBEDO = tint * power * (pow(1.0 - d, 3.0) + 0.6 * pow(1.0 - d, 14.0));
}
