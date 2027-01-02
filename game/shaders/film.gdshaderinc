// The look of the film (film/src): its colours, its lens, its light. Every shader of a film night ends in grade().
#include "beam.gdshaderinc"
global uniform vec3 film_lens;        // x exposure, y how dark the corners are, z grain
// the hour of this night, see Mood.FILM
global uniform vec3 film_low;         // the sky at the horizon
global uniform vec3 film_top;
global uniform vec3 film_moon;
global uniform vec3 film_air;         // how much of: clouds, stars, mist
global uniform vec3 film_day_low;
global uniform vec3 film_day_mid;
global uniform vec3 film_day_top;
const vec3 GOLD = vec3(1.0, 0.66, 0.30);
#define MOONLIGHT film_moon
#define NIGHT_TINT (film_moon / vec3(0.34, 0.45, 0.60))    // the baked moon was of one colour
const vec3 MOON = vec3(-0.663, 0.599, -0.449);       // where the baked moon stands, see blender/film/scene.py
const vec3 LAMPDIR = vec3(-0.799, 0.449, 0.400);

float h12(vec2 p) { vec3 a = fract(vec3(p.xyx) * 0.1031); a += dot(a, a.yzx + 33.33); return fract((a.x + a.y) * a.z); }

vec3 aces(vec3 v) {
	v = vec3(dot(v, vec3(0.59719, 0.35458, 0.04823)), dot(v, vec3(0.07600, 0.90834, 0.01566)), dot(v, vec3(0.02840, 0.13383, 0.83777)));
	v = (v * (v + 0.0245786) - 0.000090537) / (v * (0.983729 * v + 0.4329510) + 0.238081);
	return clamp(vec3(dot(v, vec3(1.60475, -0.53108, -0.07367)), dot(v, vec3(-0.10208, 1.10813, -0.00605)), dot(v, vec3(-0.00327, -0.07276, 1.07602))), 0.0, 1.0);
}
// light in, picture out
vec3 grade(vec3 c, vec2 uv, vec2 frag, float t) {
	vec2 p = (uv - 0.5) * vec2(1.0, 0.72);
	c *= 1.0 - film_lens.y * dot(p, p);
	c = aces(c * 1.4 * film_lens.x);
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	c = mix(c, c * vec3(0.90, 1.0, 1.10) + vec3(0.0, 0.0015, 0.004), smoothstep(0.22, 0.0, l));
	c = mix(vec3(l), c, mix(0.84, 1.04, smoothstep(0.02, 0.25, l)));
	float g = h12(frag + fract(t * 7.0) * 311.0) + h12(frag.yx + fract(t * 7.0 + 0.37) * 173.0) - 1.0;
	c = mix(c * 12.92, 1.055 * pow(max(c, vec3(0.00001)), vec3(1.0 / 2.4)) - 0.055, step(0.0031308, c));       // this renderer shows colours as they are written
	return max(c + g * film_lens.z * (1.0 - 0.5 * l), vec3(0.0));
}

// light in the air, laid over the picture: the same curve, no tint of the night
vec3 grade_air(vec3 c, vec2 frag, float t) {
	c = aces(c * 1.4 * film_lens.x);
	c = mix(c * 12.92, 1.055 * pow(max(c, vec3(0.00001)), vec3(1.0 / 2.4)) - 0.055, step(0.0031308, c));
	return max(c + (h12(frag + fract(t * 7.0) * 311.0) - 0.5) * film_lens.z * step(0.004, c.r), vec3(0.0));
}

// the eye narrows when the lamp burns: the night round it grows deeper
float night_eye() { return mix(1.0, 0.70, smoothstep(0.0, 1.0, beam_on) * (1.0 - dawn)); }

// how strong the lamp is at d (1 is the edge of the light): brightest just inside the rim, as in the film
float beam_ring(float d) { return (0.90 + 0.34 * smoothstep(0.62, 0.92, d)) * (1.0 - 0.22 * smoothstep(0.93, 1.0, d)); }

vec3 sky_night(vec3 d) {
	float h = max(d.y, 0.0);
	float m = max(dot(d, normalize(vec3(-0.66, 0.50, -0.60))), 0.0);
	return mix(film_low, film_top, pow(clamp(h * 1.9, 0.0, 1.0), 0.55)) + MOONLIGHT * (0.030 * pow(m, 5.0) + 0.10 * pow(m, 40.0));
}
const vec3 SUNRISE = vec3(0.50, 0.075, -0.86);
vec3 sky_day(vec3 d) {
	float h = max(d.y, 0.0);
	float s = max(dot(d, normalize(SUNRISE)), 0.0);
	vec3 c = mix(mix(film_day_low, film_day_mid, smoothstep(0.0, 0.16, h)), film_day_top, smoothstep(0.05, 0.62, h));
	return c * (0.55 + 0.45 * pow(s, 2.0)) + vec3(1.0, 0.55, 0.20) * (0.55 * pow(s, 24.0) + 0.9 * pow(s, 220.0));
}
