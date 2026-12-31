class_name Land4
extends Nav
## Before the last light: the shore, the rails on the sea bed and the high rock.
## Every rule at once. The boat is made of iron and wood that stay where they are left, a day goes by
## when the light goes and comes back, what is planted grows in the dark, and the sea lifts what floats.

const TOP := 0.35
const BED := -1.7
const CLIFF := 2.5
const HIGH := -0.1
const LOW := -2.0
const ISLES: Array[Array] = [              # centre x, z, half size, slope, height; the same as in build_rock.py
	[0.0, -2.5, 5.4, 4.2, 1.7, TOP], [13.2, -1.7, 1.2, 1.3, 0.35, TOP], [17.3, -1.6, 2.4, 3.2, 0.4, CLIFF]]
const BOAT_X: Array[float] = [8.2, 9.7, 11.2, 12.7]
const BOAT_Z := 0.75
const DOWN := -1.44                        # the keel on its cradle, and afloat
const UP := -0.3
const SLATE := Vector2(1.5, -2.4)
const JUG := Vector2(5.3, -2.5)
const BRANCH: Array[Vector2] = [Vector2(12.75, 0.15), Vector2(12.95, 0.8), Vector2(13.45, 1.45), Vector2(14.25, 2.15), Vector2(15.0, 2.5)]   # x and height
const BLOCKS: Array[Rect2] = [
	Rect2(-3.5, -6.5, 3.6, 2.2), Rect2(0.5, -4.4, 2.6, 1.1), Rect2(-0.95, -2.2, 1.95, 0.85), Rect2(3.3, 0.6, 0.6, 0.4), Rect2(13.2, -2.75, 0.6, 0.4), Rect2(1.15, -2.7, 0.7, 0.4)]
const ROUNDS: Array[Vector3] = [
	Vector3(4.3, -5.1, 0.4), Vector3(-4.4, -2.9, 0.18), Vector3(3.5, -3.2, 0.18), Vector3(-0.4, 1.0, 0.18), Vector3(1.35, -0.2, 0.42), Vector3(5.3, -2.5, 0.32),
	Vector3(17.4, -1.2, 0.5), Vector3(18.6, -3.4, 0.55), Vector3(16.0, -4.0, 0.55), Vector3(19.1, -0.4, 0.2), Vector3(18.7, -2.9, 0.3),
	Vector3(4.5, -0.6, 0.28)]
enum { WET = 1, CLIMB = 2, BOAT = 10 }     # BOAT + n: where the boat can stand

var sealed := false            # tarred, so it floats
var planted := false
var stop := 0
var boat_y := DOWN


func _init(b: Beam) -> void:
	super(b)
	levels = [CLIFF, TOP, -0.4, BED]
	build(Rect2(-6.4, -6.8, 26.4, 9.8))

static func land(p: Vector2) -> float:
	var out := BED
	for i in ISLES:
		var d := Vector2(maxf(absf(p.x - i[0]) - i[2], 0), maxf(absf(p.y - i[1]) - i[3], 0)).length() / float(i[4])
		if d < 1.0:
			out = maxf(out, BED + (float(i[5]) - BED) * (1.0 - smoothstep(0.0, 1.0, d)))
	return out

static func on_steps(p: Vector2) -> bool:
	return p.x > 11.0 and p.x < 12.1 and p.y > -2.5 and p.y < -1.5

static func on_ledge(p: Vector2) -> bool:
	return p.x > 11.9 and p.x < 14.7 and p.y > -3.3 and p.y < -0.3 and land(p) > TOP - 0.1

static func on_cliff(p: Vector2) -> bool:
	return land(p) > CLIFF - 0.1

static func in_boat(p: Vector2) -> bool:       # and in the tree that grows from it
	return p.x > 12.3 and p.x < 13.0 and p.y > -0.45 and p.y < 1.0 or p.x >= 13.0 and p.x < 15.1 and p.y > 0.4 and p.y < 1.0

func boat_at(i := -1) -> Vector2:
	return Vector2(BOAT_X[stop if i < 0 else i], BOAT_Z)

func _ends(i: int) -> Array[Vector2]:
	return [Vector2(BOAT_X[i] - 1.1, BOAT_Z), Vector2(BOAT_X[i], BOAT_Z - 0.4), Vector2(BOAT_X[i], BOAT_Z + 0.4), Vector2(BOAT_X[i] + 1.1, BOAT_Z)]

func boat_dark() -> bool:
	return beam.all_dark(_ends(stop), 1.04)

func rolls() -> bool:                      # neither the wheels nor the rails ahead are rust yet
	return stop < 3 and beam.lit(boat_at(), 0.95) and beam.lit(boat_at(stop + 1), 0.95)

func afloat() -> bool:
	return sealed and boat_dark() and boat_y > UP - 0.25

func climbable() -> bool:
	return planted and stop == 3 and afloat()

func state() -> int:
	return int(beam.x * 12.0) * 32 + stop * 8 + int(climbable()) + 2 * int(beam.on > 0.98)

func gate(p: Vector2) -> int:
	if in_boat(p) and land(p) < CLIFF - 0.1 and not on_ledge(p):
		return CLIMB
	for i in 4:
		if absf(p.x - BOAT_X[i]) < 0.75 and absf(p.y - BOAT_Z) < 0.55:
			return BOAT + i
	var y := land(p)
	if on_steps(p) and y < TOP - 0.05:
		return WET
	if y >= -0.12:
		return 0
	var bare := y < BED + 0.05 or p.x < 7.3
	return WET if bare and p.x > 5.4 and p.x < 14.0 and p.y > -4.6 and p.y < 2.6 else 0

func open(g: int, p: Vector2) -> bool:
	if g == CLIMB:
		return climbable()
	if g >= BOAT and (g == BOAT + stop or g == BOAT + 3):
		return false
	return beam.lit(p, 0.94)

func stone(p: Vector2) -> bool:
	return on_steps(p) or in_boat(p)

func within(p: Vector2) -> bool:
	return p.x > -6.5 and p.x < 20.5 and p.y > -7.0 and p.y < 3.2

func height(p: Vector2) -> float:
	if in_boat(p) and climbable() and not on_ledge(p) and not on_cliff(p):
		if p.x < BRANCH[0].x:
			return lerpf(TOP, BRANCH[0].y, smoothstep(-0.4, 0.3, p.y)) + boat_y - UP
		for i in BRANCH.size() - 1:
			if p.x < BRANCH[i + 1].x:
				return lerpf(BRANCH[i].y, BRANCH[i + 1].y, inverse_lerp(BRANCH[i].x, BRANCH[i + 1].x, p.x)) + (boat_y - UP) * (1.0 - i / 4.0)
		return CLIFF
	if on_steps(p):
		return minf(TOP, BED + (TOP - BED) * (floorf((p.x - 11.05) / 0.16) + 1.0) / 7.0)
	return land(p)

func walkable(p: Vector2) -> bool:
	for b in BLOCKS:
		if b.has_point(p):
			return false
	for r in ROUNDS:
		if p.distance_to(Vector2(r.x, r.y)) < r.z:
			return false
	if p.x < 7.3:
		return land(p) >= -0.12 and p.x > -5.8 and p.y > -6.4
	return on_ledge(p) or on_cliff(p) and p.x < 19.5 and p.y > -4.6
