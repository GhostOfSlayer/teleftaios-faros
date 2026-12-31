shader_type sky;
// Every night has its own hour: the numbers come from scripts/mood.gd
global uniform float dawn;
uniform vec3 low = vec3(0.055, 0.135, 0.250);        // night, near the sea and overhead
uniform vec3 top = vec3(0.008, 0.018, 0.055);
uniform vec3 glow = vec3(0.06, 0.05, 0.075);         // what the day left behind, just above the sea
uniform vec3 moon_dir = vec3(0.42, 0.066, -1.0);
uniform vec3 moon_tint = vec3(1.0, 0.94, 0.82);
uniform float moon_size = 0.036;
uniform vec3 moon_bite = vec3(1.0, 0.0, 0.0);        // how far the shadow on it has moved: far away for a full moon
uniform float stars = 1.0;
uniform float clouds = 0.3;
uniform vec3 day_low = vec3(1.0, 0.55, 0.30);
uniform vec3 day_mid = vec3(0.62, 0.42, 0.50);
uniform vec3 day_top = vec3(0.16, 0.24, 0.46);
uniform vec3 sun_dir = vec3(0.55, 0.05, -1.0);
uniform vec3 sun_tint = vec3(1.2, 0.75, 0.35);
uniform float day_clouds = 0.5;

float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y);
}
void sky() {
	vec3 d = EYEDIR;
	float y = max(d.y, 0.0);
	float night_ = 1.0 - dawn;
	vec3 night = mix(low, top, smoothstep(0.0, 0.55, y));
	night += glow * exp(-y * 8.0);
	vec3 day = mix(mix(day_low, day_mid, smoothstep(0.0, 0.22, y)), day_top, smoothstep(0.10, 0.70, y));
	vec3 c = mix(night, day, dawn);
	// a band of old light across the sky
	float band = exp(-pow((d.y - 0.34 - d.x * 0.55) * 4.2, 2.0));
	c += vec3(0.055, 0.060, 0.105) * band * (0.55 + 0.25 * sin(d.x * 9.0 + d.y * 14.0) + 0.20 * sin(d.x * 23.0 - d.y * 17.0)) * night_ * stars;
	// long clouds that lie over the sea
	vec2 q = vec2(d.x / (abs(d.z) + 0.25) * 2.6 + TIME * 0.004, y * 15.0);
	float veil = soft(q) * 0.55 + soft(q * vec2(2.3, 2.1) + 5.0) * 0.30 + soft(q * vec2(5.1, 3.7) - TIME * 0.01) * 0.15;
	float want = mix(clouds, day_clouds, dawn);
	veil = smoothstep(0.80 - 0.55 * want, 1.05 - 0.40 * want, veil) * smoothstep(0.0, 0.05, y) * (1.0 - smoothstep(0.30, 0.85, y)) * min(1.0, want * 2.5);
	vec2 uv = vec2(atan(d.x, -d.z), asin(clamp(d.y, -1.0, 1.0))) * 38.0;
	vec2 id = floor(uv);
	float r = h2(id);
	if (r > 1.0 - 0.42 * stars && d.y > 0.01) {
		vec2 o = vec2(h2(id + 3.1), h2(id + 7.7)) * 0.7 + 0.15;
		float s = mix(0.03, 0.11, pow(h2(id + 1.7), 5.0));
		float tw = 0.75 + 0.25 * sin(TIME * (0.6 + 2.0 * r) + r * 80.0);
		c += mix(vec3(0.75, 0.86, 1.0), vec3(1.0, 0.88, 0.70), step(0.8, h2(id + 9.0))) * (1.0 - smoothstep(s * 0.35, s, length(uv - id - o))) * tw * night_ * smoothstep(0.0, 0.12, d.y) * (1.0 - veil) * min(1.0, 0.4 + stars);
	}
	vec3 m = normalize(moon_dir);
	float away = length(d - m);
	float disc = smoothstep(moon_size, moon_size * 0.93, away);
	float lit = disc * smoothstep(moon_size * 0.92, moon_size * 1.08, length(d - m - moon_bite * moon_size));
	float seas = 0.86 + 0.14 * soft((d.xy - m.xy) / moon_size * 2.2 + 3.0);
	float through = 1.0 - 0.75 * veil;
	c = mix(c, c * 0.5 + moon_tint * 0.035, disc * (1.0 - lit) * night_ * 0.6);
	c += moon_tint * seas * lit * night_ * through;
	c += (moon_tint * 0.10 + vec3(0.02, 0.05, 0.10)) * exp(-away * 13.0) * night_ * through;
	vec3 s = normalize(sun_dir);
	float sd = dot(d, s);
	vec3 lit_cloud = mix(moon_tint * (0.035 + 0.30 * exp(-away * 6.0)) + low * 0.7, mix(day_mid, sun_tint, 0.35 + 0.5 * pow(max(sd, 0.0), 6.0)), dawn);
	c = mix(c, lit_cloud, veil * mix(0.65, 0.55, dawn));
	c += sun_tint * (pow(max(sd, 0.0), 60.0) * 0.55 + pow(max(sd, 0.0), 7.0) * 0.12 + smoothstep(0.9988, 0.9992, sd)) * dawn * (1.0 - 0.5 * veil);
	COLOR = c;
}
