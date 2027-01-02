shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "film.gdshaderinc"
// The sky of the film, painted once by film/sky.mjs. Only the clouds drift and the stars breathe.
uniform sampler2D still : filter_linear_mipmap, repeat_disable;
uniform sampler2D clouds : filter_linear_mipmap, repeat_disable;
varying vec3 dir;
void vertex() { dir = VERTEX; VERTEX += (vec4(CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz, 0.0) * MODEL_MATRIX).xyz; }
vec2 place(vec3 d) { return vec2(degrees(atan(d.x, -d.z)) / 150.0 + 0.5, 1.0 - (degrees(asin(clamp(d.y, -1.0, 1.0))) + 3.0) / 60.0); }
void fragment() {
	vec3 d = normalize(dir);
	vec2 uv = place(d);
	vec3 c = texture(still, uv).rgb;
	c *= c * 0.9;
	vec3 base = mix(vec3(0.082, 0.118, 0.135), vec3(0.014, 0.024, 0.040), pow(clamp(max(d.y, 0.0) * 1.9, 0.0, 1.0), 0.55));       // what the picture was painted on
	vec3 here = mix(film_low, film_top, pow(clamp(max(d.y, 0.0) * 1.9, 0.0, 1.0), 0.55));
	base += vec3(0.34, 0.45, 0.60) * 0.030 * pow(max(dot(d, normalize(vec3(-0.66, 0.50, -0.60))), 0.0), 5.0);
	vec3 star = max(c - base * 1.25, vec3(0.0));
	star *= film_air.y * 1.6 - 0.6 > 0.0 || dot(star, vec3(1.0)) > 0.9 ? 1.0 : 0.0;
	c = c * here / mix(vec3(0.082, 0.118, 0.135), vec3(0.014, 0.024, 0.040), pow(clamp(max(d.y, 0.0) * 1.9, 0.0, 1.0), 0.55));
	c += star * 0.8 * film_air.y + star * 0.8 * sin(TIME * (1.0 + 2.0 * h12(floor(uv * vec2(420.0, 170.0)))) + 40.0 * h12(floor(uv * vec2(420.0, 170.0)) + 3.0));
	float m = max(dot(d, normalize(vec3(-0.66, 0.50, -0.60))), 0.0);
	float veil = texture(clouds, uv + vec2(TIME * 0.00022, 0.0)).r;
	veil = clamp(veil * film_air.x + max(film_air.x - 1.0, 0.0) * 0.25, 0.0, 1.0);
	float thick = texture(clouds, uv + vec2(TIME * 0.00022 - 0.010, -0.014)).r;      // towards the moon: how much stands in the way
	vec3 cloud = film_low * 0.60 * (1.15 + 0.9 * veil - 0.75 * thick) + MOONLIGHT * (0.035 * pow(m, 3.0) + 0.05 * pow(m, 14.0)) * (1.4 - thick);
	c = mix(c, cloud, veil * 0.85);
	if (dawn > 0.0) {
		vec3 day = sky_day(d);
		float s = max(dot(d, normalize(SUNRISE)), 0.0);
		day = mix(day, mix(vec3(0.42, 0.33, 0.36), vec3(1.15, 0.62, 0.33), 0.25 + 0.75 * pow(s, 3.0)) * (0.75 + 0.9 * (1.0 - thick)), veil * 0.75);
		float land = smoothstep(0.86, 0.80, dot(c, vec3(1.0)) / dot(here, vec3(1.0))) * step(d.y, 0.06);
		day = mix(day, day * vec3(0.62, 0.60, 0.68), land);
		c = mix(c * 1.85, day, dawn);
	} else c *= 1.85 * night_eye();
	ALBEDO = grade(c, SCREEN_UV, FRAGCOORD.xy, TIME);
}
