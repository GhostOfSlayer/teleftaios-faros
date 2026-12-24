shader_type sky;
global uniform float dawn;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void sky() {
	vec3 d = EYEDIR;
	float y = max(d.y, 0.0);
	vec3 night = mix(vec3(0.055, 0.135, 0.250), vec3(0.008, 0.018, 0.055), smoothstep(0.0, 0.55, y));
	vec3 day = mix(vec3(1.00, 0.55, 0.30), vec3(0.62, 0.42, 0.50), smoothstep(0.0, 0.22, y));
	day = mix(day, vec3(0.16, 0.24, 0.46), smoothstep(0.12, 0.75, y));
	vec3 c = mix(night, day, dawn);
	vec2 uv = vec2(atan(d.x, -d.z), asin(clamp(d.y, -1.0, 1.0))) * 38.0;
	vec2 id = floor(uv);
	float r = h2(id);
	if (r > 0.62 && d.y > 0.01) {
		vec2 o = vec2(h2(id + 3.1), h2(id + 7.7)) * 0.7 + 0.15;
		float s = mix(0.03, 0.10, pow(h2(id + 1.7), 5.0));
		float tw = 0.75 + 0.25 * sin(TIME * (0.6 + 2.0 * r) + r * 80.0);
		c += vec3(0.8, 0.88, 1.0) * (1.0 - smoothstep(s * 0.35, s, length(uv - id - o))) * tw * (1.0 - dawn) * smoothstep(0.0, 0.12, d.y);
	}
	float m = dot(d, normalize(vec3(0.42, 0.066, -1.0)));
	c += vec3(0.95, 0.97, 1.0) * smoothstep(0.99925, 0.99940, m) * (1.0 - dawn);
	c += vec3(0.16, 0.24, 0.40) * pow(max(m, 0.0), 260.0) * (1.0 - dawn);
	float s2 = dot(d, normalize(vec3(0.55, 0.05, -1.0)));
	c += vec3(1.2, 0.75, 0.35) * (pow(max(s2, 0.0), 60.0) * 0.55 + smoothstep(0.9988, 0.9992, s2)) * dawn;
	COLOR = c;
}
