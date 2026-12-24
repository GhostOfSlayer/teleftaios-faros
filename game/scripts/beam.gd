class_name Beam
extends RefCounted
## The light: where it falls and what that makes possible. All puzzle rules live here.

const R := Vector2(3.6, 4.5)
const Z := -1.0
const MIN_X := -4.5
const MAX_X := 15.0
const START_X := 2.8

const STAIRS: Array[Vector2] = [Vector2(0, -0.68), Vector2(0, 0.68), Vector2(2.6, -0.68), Vector2(2.6, 0.68)]
const DOOR: Array[Vector2] = [Vector2(5.0, -1.24), Vector2(5.45, -1.24), Vector2(5.9, -1.24)]
const LETTER := Vector2(8.25, -2.4)
const CHAIR := Vector2(9.25, -2.55)
const JAR := Vector2(7.45, -3.94)

var x := START_X
var on := 0.0            # 0 dark, 1 fully lit
var unbolted := false    # opened from the inside, holds while the light stays on the door


func dist(p: Vector2) -> float:
	if on < 0.02:
		return INF
	return ((p - Vector2(x, Z)) / (R * on)).length()

func lit(p: Vector2, margin := 0.98) -> bool:
	return dist(p) < margin

func stairs_whole() -> bool:
	return STAIRS.all(func(p: Vector2) -> bool: return lit(p, 0.99))

func door_gone() -> bool:
	return DOOR.all(func(p: Vector2) -> bool: return dist(p) > 1.02)

func door_whole() -> bool:
	return DOOR.all(func(p: Vector2) -> bool: return lit(p, 1.0))

func door_open() -> bool:
	return unbolted or door_gone()

func move_to(nx: float) -> void:
	x = clampf(nx, MIN_X, MAX_X)
	if door_gone():
		unbolted = false

func apply() -> void:
	RenderingServer.global_shader_parameter_set("beam_c", Vector2(x, Z))
	RenderingServer.global_shader_parameter_set("beam_r", R)
	RenderingServer.global_shader_parameter_set("beam_on", on)
