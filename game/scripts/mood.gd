class_name Mood
extends RefCounted
## The hour of each night and the colour of each dawn. Every name is a parameter of sky.gdshader or
## sea.gdshader, except the last four pairs [night, dawn], which go to the lamps of the scene.

const ALL := {
	1: {        # just after sunset: the west is still warm, a new moon follows the sun down
		low = Vector3(0.085, 0.145, 0.235), top = Vector3(0.010, 0.022, 0.062), glow = Vector3(0.20, 0.105, 0.075),
		moon_dir = Vector3(0.42, 0.105, -1.0), moon_tint = Vector3(1.0, 0.90, 0.72), moon_size = 0.034, moon_bite = Vector3(-0.62, 0.42, 0.0), moon_path = 0.55,
		stars = 0.8, clouds = 0.22, haze = 0.050, haze_tint = Vector3(0.50, 0.58, 0.76),
		day_low = Vector3(1.0, 0.60, 0.30), day_mid = Vector3(0.74, 0.50, 0.46), day_top = Vector3(0.20, 0.30, 0.50), sun_dir = Vector3(0.55, 0.05, -1.0), sun_tint = Vector3(1.25, 0.80, 0.36), day_clouds = 0.35,
		ambient = [Color(0.38, 0.45, 0.60), Color(0.88, 0.70, 0.66)], ambient_power = [1.55, 2.7], light = [Color(0.70, 0.78, 0.98), Color(1.0, 0.68, 0.38)], light_power = [1.35, 2.3],
	},
	2: {        # a full moon over the village, and a rose dawn with clouds
		low = Vector3(0.050, 0.125, 0.225), top = Vector3(0.007, 0.018, 0.058), glow = Vector3(0.045, 0.050, 0.075),
		moon_dir = Vector3(0.44, 0.075, -1.0), moon_tint = Vector3(1.0, 0.93, 0.76), moon_size = 0.052, moon_bite = Vector3(9.0, 0.0, 0.0), moon_path = 0.95,
		stars = 0.9, clouds = 0.40, haze = 0.040, haze_tint = Vector3(0.44, 0.58, 0.80),
		day_low = Vector3(1.0, 0.50, 0.42), day_mid = Vector3(0.78, 0.44, 0.56), day_top = Vector3(0.24, 0.24, 0.48), sun_dir = Vector3(0.62, 0.035, -1.0), sun_tint = Vector3(1.25, 0.62, 0.42), day_clouds = 0.85,
		ambient = [Color(0.36, 0.46, 0.62), Color(0.90, 0.66, 0.74)], ambient_power = [1.6, 2.7], light = [Color(0.72, 0.82, 1.0), Color(1.0, 0.58, 0.44)], light_power = [1.55, 2.1],
	},
	3: {        # fog that came in from the open sea, and a dawn like the inside of a shell
		low = Vector3(0.095, 0.150, 0.185), top = Vector3(0.022, 0.044, 0.068), glow = Vector3(0.040, 0.055, 0.060),
		moon_dir = Vector3(0.34, 0.12, -1.0), moon_tint = Vector3(0.80, 0.90, 0.92), moon_size = 0.040, moon_bite = Vector3(0.75, 0.15, 0.0), moon_path = 0.32,
		stars = 0.28, clouds = 0.75, haze = 0.105, haze_tint = Vector3(0.50, 0.66, 0.70),
		day_low = Vector3(0.78, 0.61, 0.52), day_mid = Vector3(0.56, 0.54, 0.60), day_top = Vector3(0.36, 0.46, 0.56), sun_dir = Vector3(0.40, 0.075, -1.0), sun_tint = Vector3(0.70, 0.52, 0.36), day_clouds = 0.65,
		ambient = [Color(0.40, 0.49, 0.56), Color(0.82, 0.76, 0.72)], ambient_power = [1.85, 2.7], light = [Color(0.70, 0.84, 0.92), Color(1.0, 0.82, 0.62)], light_power = [1.25, 1.7],
	},
	4: {        # the last one: no moon but a sliver, all the stars there are, and a sunrise that burns
		low = Vector3(0.040, 0.095, 0.205), top = Vector3(0.006, 0.012, 0.050), glow = Vector3(0.050, 0.040, 0.090),
		moon_dir = Vector3(0.50, 0.055, -1.0), moon_tint = Vector3(1.0, 0.78, 0.52), moon_size = 0.044, moon_bite = Vector3(-0.42, 0.55, 0.0), moon_path = 0.60,
		stars = 1.5, clouds = 0.10, haze = 0.035, haze_tint = Vector3(0.42, 0.54, 0.86),
		day_low = Vector3(1.0, 0.46, 0.20), day_mid = Vector3(0.92, 0.52, 0.42), day_top = Vector3(0.18, 0.34, 0.62), sun_dir = Vector3(0.48, 0.065, -1.0), sun_tint = Vector3(1.4, 0.78, 0.30), day_clouds = 0.50,
		ambient = [Color(0.36, 0.44, 0.66), Color(0.90, 0.70, 0.62)], ambient_power = [1.6, 2.7], light = [Color(0.66, 0.76, 1.0), Color(1.0, 0.62, 0.32)], light_power = [1.4, 2.6],
	},
	5: {        # the rock, before it: clouds have eaten the sky
		low = Vector3(0.060, 0.105, 0.160), top = Vector3(0.012, 0.024, 0.045), glow = Vector3(0.030, 0.045, 0.060),
		moon_dir = Vector3(0.50, 0.13, -1.0), moon_tint = Vector3(0.86, 0.92, 1.0), moon_size = 0.038, moon_bite = Vector3(0.45, 0.25, 0.0), moon_path = 0.45,
		stars = 0.30, clouds = 0.90, haze = 0.060, haze_tint = Vector3(0.42, 0.56, 0.74),
		day_low = Vector3(1.0, 0.55, 0.30), day_mid = Vector3(0.62, 0.42, 0.50), day_top = Vector3(0.16, 0.24, 0.46), sun_dir = Vector3(0.55, 0.05, -1.0), sun_tint = Vector3(1.2, 0.75, 0.35), day_clouds = 0.6,
		ambient = [Color(0.38, 0.46, 0.58), Color(0.86, 0.68, 0.70)], ambient_power = [2.0, 2.7], light = [Color(0.68, 0.80, 0.98), Color(1.0, 0.66, 0.38)], light_power = [1.3, 2.3],
	},
}

## The same hours for the nights that look like the film: sky at the horizon and above, moonlight, how much of clouds, stars and mist, then the dawn.
const FILM := {
	1: [Vector3(0.082, 0.118, 0.135), Vector3(0.014, 0.024, 0.040), Vector3(0.34, 0.45, 0.60), Vector3(1, 1, 1), Vector3(0.95, 0.52, 0.27), Vector3(0.62, 0.45, 0.42), Vector3(0.20, 0.29, 0.44)],
	2: [Vector3(0.078, 0.112, 0.146), Vector3(0.011, 0.019, 0.042), Vector3(0.37, 0.47, 0.61), Vector3(1.15, 1.0, 0.8), Vector3(0.98, 0.47, 0.36), Vector3(0.68, 0.42, 0.47), Vector3(0.24, 0.26, 0.43)],
	3: [Vector3(0.082, 0.132, 0.138), Vector3(0.022, 0.039, 0.048), Vector3(0.31, 0.46, 0.55), Vector3(1.5, 0.4, 1.9), Vector3(0.88, 0.60, 0.44), Vector3(0.64, 0.55, 0.53), Vector3(0.33, 0.42, 0.50)],
	4: [Vector3(0.074, 0.096, 0.142), Vector3(0.010, 0.013, 0.036), Vector3(0.34, 0.42, 0.62), Vector3(0.35, 1.5, 0.7), Vector3(1.10, 0.46, 0.17), Vector3(0.76, 0.43, 0.35), Vector3(0.19, 0.29, 0.47)],
	5: [Vector3(0.068, 0.102, 0.126), Vector3(0.014, 0.022, 0.034), Vector3(0.33, 0.44, 0.57), Vector3(1.7, 0.3, 1.2), Vector3(0.95, 0.52, 0.30), Vector3(0.58, 0.42, 0.45), Vector3(0.18, 0.25, 0.40)],
}
const FILM_NAMES: Array[StringName] = [&"film_low", &"film_top", &"film_moon", &"film_air", &"film_day_low", &"film_day_mid", &"film_day_top"]

static func give(hour: int, to: ShaderMaterial, names: Array) -> void:
	for n: String in names:
		to.set_shader_parameter(n, ALL[hour][n])
