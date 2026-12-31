shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
#include "beam.gdshaderinc"

uniform int era = 0;          // 0 both times, 1 only now, 2 only in the light
uniform bool front_wall = false;
uniform float cut_y = 1.82;   // the front wall is taken away above this height
uniform float lamp = 1.0;     // strength of baked and glowing light
uniform bool outline = true;   // shown as a pale outline while the last light is being aimed
uniform float highlight = 0.0;
uniform bool rises = false;    // it stands up out of the ground the first time a place is lit
uniform float wake = 2.0;      // 0 to 1 the walls rise, 1 to 2 the lamps in them are lit one by one
uniform float ground = 0.0;
uniform vec4 raised = vec4(0.0, -1.0, 0.0, 0.0);   // x from, x to, z up to, height of the terrace
uniform bool plain_edge = false;    // see strong_edge
uniform float haze = 0.05;     // low mist from the sea, only where it is dark
uniform vec3 haze_tint = vec3(0.45, 0.60, 0.80);
global uniform float cutaway;
varying vec3 wp;
varying vec3 wn;
varying float rising;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 was = p;
	rising = 0.0;
	if (UV.x > 0.0) {          // grass, leaves, washing and sails: UV.x is how much they give
		float gust = 0.55 + 0.45 * sin(TIME * 0.43 - p.x * 0.22);
		p.xz += UV.x * gust * 0.055 * vec2(0.7 + sin(TIME * 1.6 - p.x * 0.8 + p.z * 0.5) + 0.4 * sin(TIME * 4.1 + p.x * 2.7 + p.z * 3.1), 0.8 * sin(TIME * 1.3 + p.z * 1.1 - p.x * 0.5));
	}
	if (era == 2) {
		float far = length((p.xz - beam_c) / max(beam_r * beam_on, vec2(0.001)));
		if (UV.y > 0.0) p.y -= UV.y * smoothstep(0.80, 0.99, far) * (1.0 - dawn);      // blades that sprout as the light reaches them
		else if (rises && wake < 1.0) {
			float stand = p.x > raised.x && p.x < raised.y && p.z < raised.z ? raised.w : ground;
			if (UV2.y > stand + 0.09) {      // floors are there at once; every stone and tile comes up by itself, the low ones first
				float k = clamp(wake * 2.5 - UV2.x * 1.5, 0.0, 1.0);
				float q = k - 1.0;
				float up = 1.0 + 1.9 * q * q * q + 0.9 * q * q;      // a little too far, and back
				p.y -= (UV2.y - stand + 0.4) * (1.0 - up);
				rising = 4.0 * k * (1.0 - k);
			}
		}
	}
	wp = p;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	VERTEX += (vec4(p - was, 0.0) * MODEL_MATRIX).xyz / max(dot(MODEL_MATRIX[1].xyz, MODEL_MATRIX[1].xyz), 0.0001);
}

float bayer2(vec2 p) {
	p = floor(p);
	return fract(p.x * 0.5 + p.y * p.y * 0.75);
}

void fragment() {
	float d = beam_d(wp, TIME);
	if (era == 1 && d < 1.0) discard;
	float ghost = 0.0;
	if (era == 2 && d >= 1.0) {
		// a pale outline in place of what the light would bring back; it is see-through and casts no shadow
		if (IN_SHADOW_PASS || !outline) discard;
		float facing = abs(dot(normalize(NORMAL), VIEW));
		ghost = aim_ghost(wp) * (0.16 + 0.55 * pow(1.0 - facing, 1.5));
		float grid = bayer2(FRAGCOORD.xy * 0.5) * 0.25 + bayer2(FRAGCOORD.xy) + 0.03;
		if (ghost < grid) discard;
	}
	if (front_wall && wp.y > cut_y && !IN_SHADOW_PASS) {       // it still keeps the moon out of the room
		float h = fract(sin(dot(floor(FRAGCOORD.xy), vec2(12.9898, 78.233))) * 43758.5453);
		if (h < cutaway * 1.02) discard;
	}
	vec3 n = wn;
	if (!FRONT_FACING) { n = -n; NORMAL = -NORMAL; }
	vec3 col = pow(COLOR.rgb, vec3(2.2));
	// lamplight pulls green towards olive and gold, and leaves red and white alone
	float green = clamp((col.g - max(col.r, col.b)) * 9.0, 0.0, 1.0);
	float patch_ = 0.5 + 0.25 * sin(wp.x * 0.9 + 1.7 * sin(wp.z * 0.6)) + 0.25 * sin(wp.z * 1.3 - wp.x * 0.5);     // no two spots of a meadow are the same green
	vec3 olive = mix(vec3(col.g * 0.50, col.g * 0.70, col.b * 0.6 + col.g * 0.17), vec3(col.g * 0.80, col.g * 0.76, col.b * 0.5 + col.g * 0.13), patch_);
	vec3 tuned = mix(col, olive, green * 0.85);
	// night: colours sleep. Only the lamp wakes them.
	float grey = dot(col, vec3(0.30, 0.55, 0.15));
	float awake = max(1.0 - smoothstep(0.93, 1.0, d), dawn);
	float calm = mix(1.0, 0.62, awake * smoothstep(0.30, 0.75, min(col.r, min(col.g, col.b))));      // whitewash must not burn out in the lamp
	tuned *= calm;
	vec3 asleep = mix(vec3(grey), col, 0.58 - 0.24 * green) * vec3(0.98, 1.0, 1.02);
	ALBEDO = mix(asleep, tuned * 0.75, awake);
	vec3 warm = mix(tuned, vec3(dot(tuned, vec3(0.35, 0.55, 0.10))), 0.10);
	float inside = 1.0 - smoothstep(0.93, 1.0, d);
	float fall = mix(1.12, 0.40, smoothstep(0.05, 1.0, d));
	float lam = 0.38 + 0.62 * clamp(dot(n, normalize(vec3(-0.55, 0.62, 0.56))) * 0.75 + 0.25, 0.0, 1.0);
	vec3 e = (warm * 0.95 + 0.012) * inside * fall * lam * vec3(1.78, 1.32, 0.84);
	// some of the light spills over the edge onto the ruins, and the ground breathes a little mist
	float spill = step(1.0, d) * exp(-(d - 1.0) * 3.2) * beam_on;
	e += (asleep * 0.75 + 0.012) * spill * lam * vec3(1.15, 0.66, 0.28);
	float kindled = 1.0;
	if (era == 2 && wake < 2.0) {
		float turn = 0.72 * fract(sin(dot(floor(wp.xz * 0.8), vec2(12.9898, 78.233))) * 43758.5453);
		kindled = smoothstep(turn, turn + 0.2, wake - 1.0);
	}
	float source = step(0.9, COLOR.a);
	vec3 baked = col * calm * COLOR.a * vec3(2.4, 1.5, 0.75) * lamp * kindled;
	e += baked * 1.25 * (1.0 - source);
	e = e * 1.32 / (1.0 + 0.62 * max(e.r, max(e.g, e.b)));       // white walls and tables keep their edges
	e += baked * source;
	e += (tuned + 0.04) * vec3(1.5, 0.85, 0.30) * rising * 0.55;
	float rim = exp(-pow((d - 1.0) * 46.0, 2.0)) * step(0.02, beam_on);
	e += vec3(1.7, 0.95, 0.32) * rim * mix(1.5, 0.75, beam_on);
	// where nobody has lit anything, the sea breathes a low mist over the ground
	float drift = 0.55 + 0.25 * sin(wp.x * 0.33 - TIME * 0.11 + 1.3 * sin(wp.z * 0.41)) + 0.20 * sin(wp.z * 0.8 + wp.x * 0.21 + TIME * 0.07);
	e += haze_tint * haze * drift * exp(-max(wp.y + 0.5, 0.0) * 0.75) * step(1.0, d) * (1.0 - dawn * 0.75);
	e += vec3(0.45, 0.62, 1.0) * aim_ring(wp, TIME) * 0.8;
	e += col * highlight * vec3(1.0, 0.8, 0.45);
	if (ghost > 0.0) { ALBEDO = vec3(0.0); e = vec3(0.30, 0.46, 0.85) * (0.75 + 0.5 * dot(col, vec3(0.33))) + col * lamp * COLOR.a * vec3(0.9, 0.5, 0.2); }
	if (plain_edge) {
		vec2 s = strong_edge(wp);
		ALBEDO *= 1.0 - s.y;
		e = mix(mix(e, vec3(0.0), s.y), vec3(1.5, 1.45, 1.25), s.x);
	}
	EMISSION = e;
}
