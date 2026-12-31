class_name Land2
extends Nav
## The village street. What is planted in the light has grown in the dark, what is written
## in the light gets an answer, and what is made of iron is still there. A basket is full in the
## light and empty in the dark, so the scales tip only when the edge of the light falls between.

const F := 0.15                            # floor of the coffee house and the school
const TH := 2.0                            # height of the orchard terrace
const TERRACE := Rect2(-6.1, -5.4, 4.6, 5.6)
const CAFE := Rect2(0.0, -5.2, 6.4, 3.95)
const SCHOOL := Rect2(12.8, -5.2, 6.8, 3.85)
const FIG := Rect2(-7.0, -1.9, 1.2, 0.8)
const CART_X: Array[float] = [11.0, 12.9, 14.8, 16.7]
const CART_Z := -0.7
const POT := Vector2(-11.8, -0.9)
const BED_A := Vector2(-9.6, -1.5)
const BED_B := Vector2(-7.05, -1.5)
const TRUNK: Array[Vector2] = [Vector2(-7.2, -1.5), Vector2(-6.6, -1.4), Vector2(-6.0, -1.5)]
const PAN_L := Vector2(-4.75, -2.2)         # the scales; the tin is under the right basket
const PAN_R := Vector2(-2.35, -2.2)
const TIN := PAN_R
const SMALL := Vector2(-9.9, -2.9)          # a small pair of scales that shows how the large one thinks
const SMALL_ARM := 0.5
const SLATE := Vector2(4.25, -1.37)
const KEY_POT := Vector2(2.15, -1.12)
const CAFE_DOOR: Array[Vector2] = [Vector2(2.6, -1.45), Vector2(3.5, -1.45)]
const LIST := Vector2(2.75, -4.78)
const FLAP: Array[Vector2] = [Vector2(5.25, -3.5), Vector2(5.9, -3.5)]     # the end of the counter; it was wood, and rotted away
const WINDOW: Array[Vector2] = [Vector2(16.1, -1.5), Vector2(17.3, -1.5)]
const BOARD: Array[Vector2] = [Vector2(16.3, -4.75), Vector2(18.1, -4.75)]
const BLOCKS: Array[Rect2] = [
	Rect2(-4.7, -5.4, 2.8, 2.45), Rect2(-3.95, -2.6, 2.05, 0.8), Rect2(-5.55, -2.15, 1.75, 1.3), Rect2(-2.7, -1.2, 1.05, 0.6),        # terrace
	Rect2(-5.6, -4.7, 0.5, 0.35), Rect2(-13.85, 0.8, 0.5, 0.4), Rect2(-1.2, 2.4, 0.5, 0.4), Rect2(10.35, 2.4, 0.5, 0.4), Rect2(14.35, -4.6, 0.5, 0.4),      # winches
	Rect2(-0.2, -0.65, 1.9, 0.95), Rect2(4.8, -0.65, 1.9, 1.0), Rect2(1.95, -1.4, 0.4, 0.45), Rect2(5.8, -1.3, 0.45, 0.45),        # in front of the coffee house
	Rect2(0.4, -3.8, 4.75, 0.65), Rect2(0.6, -2.9, 1.8, 1.0), Rect2(0.5, -4.8, 0.85, 0.75),                              # inside it
	Rect2(7.4, -1.7, 2.65, 0.65), Rect2(15.4, -3.45, 1.15, 0.95), Rect2(16.65, -3.45, 1.1, 0.95), Rect2(17.8, -4.1, 1.3, 2.4), Rect2(15.15, -4.8, 0.55, 0.6),   # bench, desks, stove
	Rect2(15.5, -1.5, 0.4, 0.45), Rect2(17.9, -1.45, 1.6, 0.4)]
const ROUNDS: Array[Vector3] = [
	Vector3(-11.8, -0.9, 0.42), Vector3(-9.6, -1.5, 0.62), Vector3(-7.1, -1.5, 0.45), Vector3(-13.2, -3.4, 0.35), Vector3(-10.9, -3.9, 0.35), Vector3(-8.6, -3.6, 0.35),
	Vector3(8.7, -3.0, 0.95), Vector3(-1.65, -3.1, 0.3), Vector3(-4.75, -2.2, 0.5), Vector3(-5.75, -0.1, 0.25), Vector3(0.0, 0.95, 0.15), Vector3(6.45, 0.95, 0.15), Vector3(12.0, 2.9, 0.15),
	Vector3(-1.0, -0.9, 0.15), Vector3(-14.6, -0.6, 0.15), Vector3(-12.9, 2.95, 0.42), Vector3(19.75, -1.2, 0.3), Vector3(19.3, -0.4, 0.22),
	Vector3(-9.9, -2.9, 0.35)]            # the small scales
enum { FIG_GATE = 1, CAFE_GATE = 2, FLAP_GATE = 4, WINDOW_GATE = 3, CART_GATE = 10 }     # CART_GATE + n: where the cart can stand

var planted := {a = false, b = false}
var unlocked := false
var pinned := false            # the scales are held the way they tipped
var cart := 0


func _init(b: Beam) -> void:
	super(b)
	levels = [TH, 1.0, F, 0.0]
	build(Rect2(-15.2, -5.4, 36.0, 9.4))

func fig_open() -> bool:
	return planted.b and beam.all_dark(TRUNK)

func tilt() -> int:                        # 1: the left basket is the heavy one and the tin is free
	return int(beam.lit(PAN_L)) - int(beam.lit(PAN_R))

func small_tilt() -> int:
	return int(beam.lit(SMALL - Vector2(SMALL_ARM, 0))) - int(beam.lit(SMALL + Vector2(SMALL_ARM, 0)))

func tin_free() -> bool:
	return pinned or tilt() == 1

func cafe_open() -> bool:
	return unlocked and beam.all_lit(CAFE_DOOR)

func flap_gone() -> bool:
	return beam.all_dark(FLAP)

func behind_counter(p: Vector2) -> bool:
	return in_cafe(p) and p.y < -3.3

func window_gone() -> bool:
	return beam.all_dark(WINDOW)

func cart_at(i := -1) -> Vector2:
	return Vector2(CART_X[cart if i < 0 else i], CART_Z)

func cart_rolls() -> bool:                 # its wheels turn only where it is not yet rust
	return cart < 3 and beam.lit(cart_at(), 0.9) and beam.lit(cart_at(cart + 1), 0.9)

func state() -> int:
	return int(fig_open()) + 2 * int(cafe_open()) + 4 * int(window_gone()) + 8 * cart + 64 * int(flap_gone())

func on_terrace(p: Vector2) -> bool:
	return TERRACE.has_point(p)

func in_cafe(p: Vector2) -> bool:
	return p.x > 0.4 and p.x < 6.0 and p.y > -4.8 and p.y < -1.5

func in_school(p: Vector2) -> bool:
	return p.x > 13.2 and p.x < 19.2 and p.y > -4.8 and p.y < -1.55

func _climb(p: Vector2) -> bool:           # over the cart and through the window
	return p.x > 16.35 and p.x < 17.05 and p.y > -1.95 and p.y < -0.25

func gate(p: Vector2) -> int:
	if FIG.has_point(p):
		return FIG_GATE
	if p.x > 2.7 and p.x < 3.4 and p.y > -1.95 and p.y < -1.0:
		return CAFE_GATE
	if p.x > 5.1 and p.x < 6.0 and p.y > -3.85 and p.y < -3.1:
		return FLAP_GATE
	if _climb(p):
		return WINDOW_GATE
	for i in 4:
		if absf(p.x - CART_X[i]) < 0.72 and absf(p.y - CART_Z) < 0.42:
			return CART_GATE + i
	return 0

func open(g: int, _p: Vector2) -> bool:
	match g:
		FIG_GATE: return fig_open()
		CAFE_GATE: return cafe_open()
		FLAP_GATE: return flap_gone()
		WINDOW_GATE: return cart == 3 and window_gone()
	if g == CART_GATE + 3 and cart == 3:
		return false
	return g != CART_GATE + cart

func stone(p: Vector2) -> bool:
	return in_cafe(p) or in_school(p) or _climb(p)

func within(p: Vector2) -> bool:
	return ((p - Vector2(2.5, -2.4)) / Vector2(24.5, 8.6)).length() < 1.05

func height(p: Vector2) -> float:
	if FIG.has_point(p):
		return TH * smoothstep(-7.05, -6.05, p.x)
	if on_terrace(p):
		return TH
	if _climb(p) and cart == 3:
		if p.y > -1.1:
			return 0.74 * smoothstep(-0.2, -0.42, p.y)
		return 0.74 + (F + 1.1 - 0.74) * smoothstep(-1.05, -1.35, p.y) if p.y > -1.62 else lerpf(F, F + 1.1, smoothstep(-1.95, -1.65, p.y))
	if CAFE.grow_side(SIDE_BOTTOM, 0.2).has_point(p) or SCHOOL.grow_side(SIDE_BOTTOM, 0.15).has_point(p):
		return F
	return 0.0

func walkable(p: Vector2) -> bool:
	for b in BLOCKS:
		if b.has_point(p):
			return false
	for r in ROUNDS:
		if p.distance_to(Vector2(r.x, r.y)) < r.z:
			return false
	if in_cafe(p):
		return Rect2(0.6, -4.6, 5.2, 2.85).has_point(p)
	if in_school(p):
		return Rect2(13.45, -4.55, 5.5, 2.65).has_point(p)
	if CAFE.has_point(p) or SCHOOL.has_point(p):
		return false
	if TERRACE.grow(0.35).has_point(p):
		return Rect2(-5.9, -5.1, 4.2, 5.1).has_point(p)
	var e := Vector2((p.x - 2.5) / 24.5, (p.y + 2.4) / 8.6).length()
	return e < 0.78 and p.y > -4.0 and p.x > -14.8 and p.x < 20.5
