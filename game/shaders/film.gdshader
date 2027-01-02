shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
#include "film.gdshaderinc"
// Everything solid in a night that looks like the film. Its light was baked by blender/film/bake.py:
// light_n under the moon, light_l in the beam of the lamp, light_w from the lamps of the house, light_d at dawn.
uniform int era = 0;           // 0 both times, 1 only now, 2 only in the light
uniform bool thin = false;     // leaves and ropes: the light is in the corners, not in a picture
uniform bool stones = false;   // the stones of the walls, seen only while the house builds itself
uniform bool front_wall = false;
uniform float cut_y = 1.82;
uniform float lamp = 1.0;
uniform float highlight = 0.0;
uniform bool rises = false;
uniform float wake = 2.0;
uniform bool plain_edge = false;
uniform float lift = 0.0;      // opens the deepest shadows, where a night is full of walls
uniform bool view = false;      // the whole island from the sea: no beam, every place with its own lamps
uniform vec4 homes[6];          // where they are, and how bright they burn
uniform float water = -99.0;    // where the sea of now would stand: under it the light falls through the edge of the water
uniform vec4 lantern = vec4(0.0, -99.0, 0.0, 0.0);    // what the keeper carries: where, how bright
uniform vec4 who = vec4(0.0, -99.0, 0.0, 0.0);        // where he stands, for his shadow
uniform sampler2D light_n : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D light_l : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D light_w : filter_linear_mipmap, repeat_disable;
uniform sampler2D light_d : filter_linear_mipmap, repeat_disable;
uniform sampler2D pieces : filter_nearest, repeat_disable;
uniform sampler3D noise3 : filter_linear_mipmap, repeat_enable;
global uniform float cutaway;
varying vec3 wp;
varying vec3 wn;
varying vec4 c1;
varying vec3 state;            // x how far the piece has come back, y kind of piece, z glow while it flies

vec3 turn(vec3 v, vec3 a, float r) { float c = cos(r); return v * c + cross(a, v) * sin(r) + a * dot(a, v) * (1.0 - c); }

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 was = p;
	c1 = CUSTOM0;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	state = vec3(1.0, 0.0, 0.0);
	if (UV2.y > 0.0) {          // leaves, washing: UV2.y is how much they give
		float a = TIME * 1.15 + p.x * 0.35 + p.z * 0.22;
		p += UV2.y * vec3(sin(a) + 0.45 * sin(a * 2.3 + p.y * 1.7) + 0.25 * sin(a * 5.1 + p.z * 3.0), 0.12 * sin(a * 1.7 + p.x), 0.6 * cos(a * 0.83 + p.z * 0.4) + 0.3 * sin(a * 3.1 + p.x * 2.0)) * 0.050;
		if (thin) p += UV2.y * 0.010 * vec3(sin(TIME * 6.0 + p.x * 31.0), cos(TIME * 7.0 + p.z * 37.0), 0.0);
	}
	if (era == 2) {
		int id = int(UV2.x + 0.5) * 3;
		ivec2 at = ivec2(id % textureSize(pieces, 0).x, id / textureSize(pieces, 0).x);
		vec4 a = texelFetch(pieces, at, 0), b = texelFetch(pieces, at + ivec2(1, 0), 0), c = texelFetch(pieces, at + ivec2(2, 0), 0);
		float d = length((a.xz - beam_c) / max(beam_r * beam_on, vec2(0.001)));
		state.y = c.w;
		if (rises && wake < 1.0) {
			// each piece flies from where it lay to where it belongs: up first, then across, a little too high, and down
			float k = clamp(wake * 2.1 - a.w * 1.1, 0.0, 1.0);
			state.x = k;
			if (c.w > 0.5 && c.w < 1.5) {
				float ey = smoothstep(0.0, 0.72, k), ex = smoothstep(0.06, 0.88, k), q = clamp((k - 0.72) / 0.28, 0.0, 1.0);
				vec3 o = turn(p - a.xyz, c.xyz, b.w * (1.0 - smoothstep(0.0, 0.84, k))) * mix(stones ? 0.9 : 0.5, 1.0, smoothstep(0.0, 0.35, k));
				wn = turn(wn, c.xyz, b.w * (1.0 - smoothstep(0.0, 0.84, k)));
				if (!stones && k <= 0.0) o *= 0.0;
				p = a.xyz + o + vec3(b.x * (1.0 - ex), b.y * (1.0 - ey) + 0.30 * smoothstep(0.1, 0.72, k) * (1.0 - q * q), b.z * (1.0 - ex));
				state.z = smoothstep(0.0, 0.2, k) * (1.0 - smoothstep(0.75, 1.0, k));
			}
		} else if (c.w > 0.5 && c.w < 1.5 && dawn < 0.5 && !front_wall) {
			// at the rim of the light the pieces are still loose
			float e = smoothstep(0.90, 1.04, d) * (1.0 - dawn);
			p = a.xyz + turn(p - a.xyz, c.xyz, b.w * 0.10 * e) + vec3(b.x, abs(b.y) * 0.5, b.z) * 0.05 * e;
		}
	}
	wp = p;
	VERTEX += (vec4(p - was, 0.0) * MODEL_MATRIX).xyz / max(dot(MODEL_MATRIX[1].xyz, MODEL_MATRIX[1].xyz), 0.0001);
}

void fragment() {
	float d = view ? 9.0 : beam_d(wp, TIME);
	if (!view && era == 1 && (d < 1.0 || dawn > 0.5)) discard;
	float in_ = view ? 0.0 : max(1.0 - smoothstep(0.985, 1.0, d), step(0.5, dawn));
	if (!view && era == 2 && d >= 1.0 && dawn < 0.5) discard;
	if (front_wall && wp.y > cut_y && h12(floor(FRAGCOORD.xy)) < cutaway * 1.02) discard;
	vec3 e = vec3(0.0);
	float hot = 0.0;
	if (era == 2 && state.y > 1.5 && state.x < 1.0) {        // whitewash and boards spread over the stones
		float m = texture(noise3, wp * 0.13 + 0.13).r * 0.5 + texture(noise3, wp * 0.5).g * 0.34 + texture(noise3, wp * 1.7).g * 0.16;
		float keep = mix(0.78, 0.18, smoothstep(0.30, 1.0, state.x));
		if (m < keep) discard;
		hot = smoothstep(0.045, 0.0, m - keep) * smoothstep(0.3, 0.45, state.x);
	}
	if (stones && (state.x >= 1.0 || wake >= 1.0)) discard;

	vec3 night = vec3(0.0), day = vec3(0.0), lit = vec3(0.0), warm = vec3(0.0);
	if (view) {
		if (thin) { night = COLOR.rgb * COLOR.rgb * 0.34; warm = COLOR.a * COLOR.a * 3.0 * vec3(1.0, 0.52, 0.20); day = c1.rgb * c1.rgb * 2.6; }
		else {
			night = texture(light_n, UV).rgb; night *= night * 0.34;
			warm = texture(light_w, UV).rgb; warm *= warm * 3.0;
			day = texture(light_d, UV).rgb; day *= day * 2.6;
		}
	} else if (stones) {
		vec3 n = normalize(wn);
		float pit = texture(noise3, wp * 1.9 + UV2.x * 0.37).g * 0.5 + texture(noise3, wp * 5.3 + UV2.x * 0.71).b * 0.5;
		lit = COLOR.rgb * COLOR.rgb * mix(0.22, 1.05, smoothstep(0.30, 0.66, pit)) * (GOLD * 2.5 * max(dot(n, LAMPDIR), 0.0) + vec3(0.20, 0.15, 0.10));
	} else if (thin) {
		if (era == 1) night = COLOR.rgb * COLOR.rgb * 0.34;
		else if (era == 0) { night = COLOR.rgb * COLOR.rgb * 0.34; lit = c1.rgb * c1.rgb * 3.0; day = lit * vec3(0.75, 0.85, 1.1); }
		else { lit = COLOR.rgb * COLOR.rgb * 3.0; day = c1.rgb * c1.rgb * 2.6; warm = COLOR.a * COLOR.a * 3.0 * vec3(1.0, 0.52, 0.20); }
	} else {
		if (era != 2) { night = texture(light_n, UV).rgb; night *= night * 0.34; }
		if (era != 1) {
			lit = texture(light_l, UV).rgb; lit *= lit * 3.0;
			warm = texture(light_w, UV).rgb; warm *= warm * 3.0;
			if (dawn > 0.0) { day = texture(light_d, UV).rgb; day *= day * 2.6; }
		}
	}
	if (wp.y < water) {
		lit += (lit + 0.0015) * vec3(1.6, 2.2, 1.9) * smoothstep(0.16, 0.0, dot(lit, vec3(0.3, 0.6, 0.1)));      // the walls of water give their light to the shadows
		day += day * 0.9 * smoothstep(0.2, 0.0, dot(day, vec3(0.3, 0.6, 0.1)));
		float w1 = texture(noise3, vec3(wp.xz * 0.30, TIME * 0.06)).g, w2 = texture(noise3, vec3(wp.zx * 0.41 + 0.3, 0.5 - TIME * 0.05)).b;
		float net = smoothstep(0.07, 0.0, abs(w1 - 0.5)) * 0.6 + smoothstep(0.06, 0.0, abs(w2 - 0.5)) * 0.6;
		float near = smoothstep(0.35, 1.0, d) * smoothstep(0.0, 0.5, water - wp.y);
		lit *= 1.0 + near * (net * net * vec3(0.9, 1.25, 0.95) - vec3(0.30, 0.16, 0.18));
		vec3 wv = normalize(CAMERA_POSITION_WORLD - wp), wr = normalize(wn + (texture(noise3, wp * 1.7).rgb - 0.5) * 0.55);      // wet: it gives the lamp back
		lit += GOLD * 0.55 * pow(max(dot(reflect(-wv, wr), LAMPDIR), 0.0), 14.0) * smoothstep(0.0, 0.15, dot(lit, vec3(0.5)));
	}
	float moved = 1.0 + 0.5 * state.z;
	night *= NIGHT_TINT;
	night *= 1.0 + lift * smoothstep(0.014, 0.0, dot(night, vec3(0.3, 0.6, 0.1)));
	if (!view && era == 2) night = lit * vec3(0.06, 0.09, 0.14);      // at dawn, where the beam has gone

	// the shadow he throws away from the lamp, and the small one under his feet
	vec3 q = wp - who.xyz;
	float along = clamp(dot(q, vec3(-0.25, 0.9, 0.2)), 0.0, 1.0);
	float s = clamp(dot(vec3(0.0, 0.55, 0.0) - q, LAMPDIR), 0.0, 6.0);
	vec3 near = q + LAMPDIR * s;
	float dark = length(vec3(near.x, near.y - clamp(near.y, 0.20, 0.95), near.z));
	float cast = who.w * smoothstep(0.34, 0.14 - 0.02 * s, dark) * step(0.02, s + 0.3);
	float foot = who.w * smoothstep(0.46, 0.05, length(q * vec3(1.0, 1.6, 1.0)));

	float fall = beam_ring(d);
	float kindled = 1.0;
	if (era == 2 && wake < 2.0) {
		float turn_ = 0.72 * h12(floor(wp.xz * 0.8));
		kindled = smoothstep(turn_, turn_ + 0.2, wake - 1.0);
	}
	vec3 dark_side = night * 2.1 * mix(1.0, night_eye(), 0.45);
	// what the lit ground gives back to the stones around it
	float spill = exp(-max(d - 1.0, 0.0) * 3.4) * smoothstep(0.0, 0.6, beam_on) * (1.0 - dawn);
	dark_side += night * vec3(5.4, 3.0, 1.1) * spill;
	if (lantern.w > 0.0) {
		vec3 l = lantern.xyz - wp;
		float r2 = dot(l, l);
		dark_side += (night * 3.0 + 0.004) * vec3(1.0, 0.60, 0.29) * lantern.w * max(dot(normalize(wn), l / sqrt(r2)) * 0.7 + 0.3, 0.0) * 5.0 / (r2 + 0.35) * smoothstep(20.0, 4.0, r2);
	}
	if (era == 0) {          // the lantern room spills on the head of the tower
		float h2 = dot(wp - lamp_pos, wp - lamp_pos);
		dark_side += night * vec3(7.0, 3.6, 1.2) * smoothstep(0.0, 0.6, beam_on) * (1.0 - dawn) * 4.0 / (h2 + 3.0);
	}
	dark_side *= 1.0 - 0.55 * foot;
	vec3 bright = lit * 0.90 * fall * (1.0 - 0.72 * cast) * (1.0 - 0.35 * foot) * moved;
	bright = mix(bright, day * vec3(1.72, 1.36, 1.02), smoothstep(0.5, 1.0, dawn));
	bright += warm * lamp * kindled * (1.0 - 0.75 * dawn) * (1.0 - 0.45 * foot);
	e = mix(dark_side, bright, in_);
	if (dawn > 0.0 && dawn < 1.0 && era != 2) e = mix(e, max(e, day * vec3(0.66, 0.54, 0.44)), smoothstep(0.0, 0.5, dawn));
	if (view) {
		float on = 0.0, near_ = 9.0;
		for (int i = 0; i < 6; i++) {
			vec3 o = (wp - homes[i].xyz - vec3(0.0, 0.3, -0.35)) * vec3(0.62, 0.5, 1.0);
			float r = length(o);
			if (era != 0) { if (r < near_) { near_ = r; on = homes[i].w; } }
			else on += homes[i].w * smoothstep(1.9, 0.7, r);
		}
		e = dark_side * 1.15 + warm * on * 1.5 * (1.0 - 0.6 * dawn);
		e = mix(e, day * vec3(1.72, 1.36, 1.02) + warm * on * 0.5, smoothstep(0.0, 1.0, dawn));
	}
	e += GOLD * hot * 1.6;
	// the rim: a thin ember line where the two times meet
	float rim = (exp(-pow((d - 1.0) * 95.0, 2.0)) + 0.28 * exp(-pow((d - 1.0) * 24.0, 2.0))) * step(0.02, beam_on) * (1.0 - smoothstep(0.3, 0.6, dawn));
	e += GOLD * vec3(1.0, 0.86, 0.72) * rim * mix(2.6, 1.15, beam_on) * (0.55 + 0.9 * texture(noise3, wp * 0.8 + vec3(0.0, TIME * 0.05, 0.0)).g);
	e += (e + 0.03) * highlight * vec3(1.1, 0.8, 0.4);
	// the breath of the sea
	float mist = exp(-max(wp.y + 0.7, 0.0) * 0.9) * smoothstep(0.38, 0.68, texture(noise3, vec3(wp.x * 0.045 + TIME * 0.008, wp.y * 0.08, wp.z * 0.045)).r) * smoothstep(5.0, 16.0, length(CAMERA_POSITION_WORLD - wp));
	e = mix(e, film_low * 1.2, clamp(mist * 0.34 * film_air.z * (1.0 - in_), 0.0, 0.62));
	vec3 col = grade(e, SCREEN_UV, FRAGCOORD.xy, TIME);
	if (plain_edge) {
		vec2 b = strong_edge(wp);
		col = mix(mix(col, vec3(0.0), b.y), vec3(1.0, 0.97, 0.85), b.x);
	}
	ALBEDO = col;
}
