shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "film.gdshaderinc"
// Dry and low in the dark; green, tall and in flower as the light reaches it.
// Instance colour: r the light of the night where it stands, g the light of the lamp, b its own dice, a what it is: 0 meadow, 1 flower, 2 weed of the ruin, 3 garden.
uniform vec4 lantern = vec4(0.0, -99.0, 0.0, 0.0);
uniform bool plain_edge = false;
varying vec4 me;
varying vec2 blade;      // x root to tip, y its own shade
varying float life;
varying vec3 wp;
void vertex() {
	me = INSTANCE_CUSTOM;
	vec3 at = MODEL_MATRIX[3].xyz;
	float kind = floor(me.a * 3.0 + 0.5);
	float d = length((at.xz - beam_c) / max(beam_r * beam_on, vec2(0.001)));
	life = max(1.0 - smoothstep(0.86, 1.0, d), smoothstep(0.35, 0.65, dawn));
	blade = UV;
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = p.y - at.y;
	bool petal = UV2.x > 0.5;
	float size = kind > 2.5 ? life : kind > 1.5 ? 1.0 - life : mix(0.60, 1.18, life);
	if (petal) size *= kind > 0.5 && kind < 1.5 ? life : 0.0;
	p.y = at.y + h * size;
	p.xz += (p.xz - at.xz) * (1.0 - life) * 0.30;
	if (size < 0.02) p = at;
	float a = TIME * 1.15 + at.x * 0.35 + at.z * 0.22;
	float bend = UV.x * UV.x * 0.075;
	p.xz += vec2(sin(a) + 0.45 * sin(a * 2.3) + 0.25 * sin(a * 5.1 + at.z * 3.0), 0.6 * cos(a * 0.83 + at.z * 0.4) + 0.3 * sin(a * 3.1 + at.x * 2.0)) * bend;
	wp = p;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
}
void fragment() {
	float kind = floor(me.a * 3.0 + 0.5);
	float t = blade.x, s = blade.y;
	vec3 dry = mix(vec3(0.19, 0.165, 0.115), vec3(0.34, 0.295, 0.19), s) * mix(0.45, 1.25, t);
	vec3 green = mix(vec3(0.13, 0.155, 0.035), vec3(0.33, 0.315, 0.085), s * 0.6 + t * 0.5) * mix(0.35, 1.25, t);
	vec3 alb = mix(dry, green, life * (s < 0.85 ? 1.0 : 0.45));
	if (UV2.x > 0.5) alb = me.b < 0.45 ? vec3(0.60, 0.075, 0.045) : me.b < 0.8 ? vec3(0.80, 0.76, 0.66) : vec3(0.78, 0.55, 0.10);
	float d = beam_d(wp, TIME);
	float in_ = (1.0 - smoothstep(0.97, 1.0, d)) * step(0.02, beam_on);
	float through = 0.75 + 0.55 * t;
	vec3 night = alb * vec3(0.72, 0.95, 1.18) * NIGHT_TINT * me.r * 2.1 * mix(1.0, night_eye(), 0.45) * through;
	night += night * vec3(5.4, 3.0, 1.1) * exp(-max(d - 1.0, 0.0) * 3.4) * smoothstep(0.0, 0.6, beam_on) * (1.0 - dawn);
	vec3 l = lantern.xyz - wp;
	float r2 = dot(l, l);
	night += alb * vec3(1.0, 0.72, 0.42) * lantern.w * 0.9 / (r2 + 0.35) * smoothstep(20.0, 4.0, r2);
	vec3 lit = alb * vec3(1.15, 0.78, 0.37) * me.g * beam_ring(d) * through * 1.1;
	vec3 e = mix(night, lit, in_);
	e = mix(e, alb * (vec3(0.50, 0.46, 0.46) + vec3(1.1, 0.62, 0.28) * t), smoothstep(0.35, 1.0, dawn));
	float rim = exp(-pow((d - 1.0) * 60.0, 2.0)) * step(0.02, beam_on) * (1.0 - dawn);
	e += GOLD * rim * 0.45;
	vec3 o = grade(e, SCREEN_UV, FRAGCOORD.xy, TIME);
	if (plain_edge) { vec2 q = strong_edge(wp); o = mix(mix(o, vec3(0.0), q.y), vec3(1.0, 0.97, 0.84), q.x); }
	ALBEDO = o;
}
