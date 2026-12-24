class_name Beam
extends RefCounted
## The light: an ellipse on the ground. Inside it is the past, outside it is now.

var r := Vector2(3.6, 4.5)
var x := 0.0
var min_x := -4.5
var max_x := 15.0
var on := 0.0            # 0 dark, 1 fully lit
var aim := 0.0           # last night: shows where the light would fall before it burns
var track := Callable()  # how far back the light falls at each x; straight if unset


func centre() -> Vector2:
	return Vector2(x, track.call(x) if track.is_valid() else -1.0)

func dist(p: Vector2) -> float:
	if on < 0.02:
		return INF
	return ((p - centre()) / (r * on)).length()

func lit(p: Vector2, margin := 0.98) -> bool:
	return dist(p) < margin

func all_lit(points: Array[Vector2], margin := 0.99) -> bool:
	return points.all(func(p: Vector2) -> bool: return dist(p) < margin)

func all_dark(points: Array[Vector2], margin := 1.02) -> bool:
	return points.all(func(p: Vector2) -> bool: return dist(p) > margin)

func move_to(nx: float) -> void:
	x = clampf(nx, min_x, max_x)

func apply() -> void:
	RenderingServer.global_shader_parameter_set("beam_c", centre())
	RenderingServer.global_shader_parameter_set("beam_r", r)
	RenderingServer.global_shader_parameter_set("beam_on", on)
	RenderingServer.global_shader_parameter_set("beam_aim", aim)
