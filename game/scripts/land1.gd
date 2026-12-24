class_name Land1
extends Nav
## The island with the house. The stairs exist only in the light, the door only in the light too.

const TERRACE := Rect2(2.6, -4.9, 10.2, 6.1)
const HOUSE := Rect2(4.6, -4.3, 5.4, 3.1)
const ROOM := Rect2(4.95, -3.95, 4.7, 2.42)
const BLOCKS: Array[Rect2] = [            # furniture, the same places in both times
	Rect2(7.35, -3.12, 1.7, 1.0), Rect2(6.95, -2.85, 0.4, 0.5), Rect2(9.05, -2.8, 0.45, 0.5),
	Rect2(8.4, -4.0, 1.4, 0.5), Rect2(4.9, -4.0, 0.95, 1.2), Rect2(6.25, -4.0, 0.5, 0.45), Rect2(6.75, -3.95, 0.45, 0.8),
	Rect2(7.5, -1.05, 1.3, 0.5), Rect2(-1.3, 0.95, 0.6, 0.4)]
const ROUNDS: Array[Vector3] = [           # x, z, radius
	Vector3(-7.6, -2.3, 1.55), Vector3(-2.6, -3.3, 0.4), Vector3(1.1, -3.0, 0.35), Vector3(11.55, -2.3, 0.45),
	Vector3(-3.35, 1.95, 0.45), Vector3(4.75, -0.62, 0.22), Vector3(6.18, -0.8, 0.25), Vector3(3.0, 0.85, 0.25),
	Vector3(10.3, -0.75, 0.3), Vector3(12.45, 0.5, 0.15), Vector3(10.6, 0.5, 0.15)]
const STAIRS: Array[Vector2] = [Vector2(0, -0.68), Vector2(0, 0.68), Vector2(2.6, -0.68), Vector2(2.6, 0.68)]
const DOOR: Array[Vector2] = [Vector2(5.0, -1.24), Vector2(5.45, -1.24), Vector2(5.9, -1.24)]
const LETTER := Vector2(8.25, -2.4)
const CHAIR := Vector2(9.25, -2.55)
const JAR := Vector2(7.45, -3.94)
enum { STAIR_GATE = 1, DOOR_GATE = 2 }

var unbolted := false    # opened from the inside, holds while the light stays on the door
var no_lock := false     # the last night: they left the door open


func _init(b: Beam) -> void:
	super(b)
	levels = [1.5, 0.75, 0.0]
	build(Rect2(-9.0, -5.0, 22.2, 9.4))

func stairs_whole() -> bool:
	return beam.all_lit(STAIRS)

func door_gone() -> bool:
	return beam.all_dark(DOOR)

func door_whole() -> bool:
	return beam.all_lit(DOOR, 1.0)

func door_open() -> bool:
	return no_lock or unbolted or door_gone()

func state() -> int:
	if door_gone():
		unbolted = false
	return int(stairs_whole()) + 2 * int(door_open())

static func on_stairs(p: Vector2) -> bool:
	return p.x > -0.05 and p.x < 2.75 and absf(p.y) < 0.55

static func in_door(p: Vector2) -> bool:
	return p.x > 5.1 and p.x < 5.8 and p.y > -1.6 and p.y < -1.0

static func in_room(p: Vector2) -> bool:
	return HOUSE.has_point(p)

static func on_terrace(p: Vector2) -> bool:
	return TERRACE.has_point(p)

func gate(p: Vector2) -> int:
	return STAIR_GATE if on_stairs(p) else DOOR_GATE if in_door(p) else 0

func open(g: int, _p: Vector2) -> bool:
	return stairs_whole() if g == STAIR_GATE else door_open()

func stone(p: Vector2) -> bool:
	return on_terrace(p) or on_stairs(p)

func within(p: Vector2) -> bool:
	return ((p - Vector2(2.6, -1.6)) / Vector2(13.2, 7.4)).length() < 1.2

func height(p: Vector2) -> float:
	if on_terrace(p) and p.x > 2.62:
		return 1.5
	if on_stairs(p) and p.x > 0.0:
		return minf(1.5, 1.5 / 8.0 * (floorf(p.x / 0.325) + 1.0))
	return smoothstep(-4.0, -7.0, p.x) * smoothstep(-0.6, -2.0, p.y) * 0.45

func walkable(p: Vector2) -> bool:
	for b in BLOCKS:
		if b.has_point(p):
			return false
	for r in ROUNDS:
		if p.distance_to(Vector2(r.x, r.y)) < r.z:
			return false
	if in_room(p):
		return ROOM.has_point(p)
	if HOUSE.grow(0.2).has_point(p):
		return false
	if TERRACE.grow(0.3).has_point(p):
		return Rect2(2.75, -4.6, 9.75, 5.6).has_point(p)
	if p.x > 0.0 and p.x < 2.8 and absf(p.y) < 1.15:
		return false
	var e := Vector2((p.x - 2.6) / 13.2, (p.y + 1.6) / 7.4).length()
	return e < 0.76 and p.y > -4.2
