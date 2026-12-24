class_name Nav
extends RefCounted
## Walkable grid of the island. Rebuilt whenever the light changes what exists.

const CELL := 0.2
const X0 := -9.0
const Z0 := -5.0
const W := 112
const H := 48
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

var grid := AStarGrid2D.new()
var beam: Beam


func _init(b: Beam) -> void:
	beam = b
	grid.region = Rect2i(0, 0, W, H)
	grid.cell_size = Vector2(CELL, CELL)
	grid.offset = Vector2(X0, Z0)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for j in H:
		for i in W:
			grid.set_point_solid(Vector2i(i, j), not _free(pos(Vector2i(i, j))))
	refresh()

static func pos(c: Vector2i) -> Vector2:
	return Vector2(X0 + c.x * CELL, Z0 + c.y * CELL)

static func cell(p: Vector2) -> Vector2i:
	return Vector2i(clampi(roundi((p.x - X0) / CELL), 0, W - 1), clampi(roundi((p.y - Z0) / CELL), 0, H - 1))

static func on_stairs(p: Vector2) -> bool:
	return p.x > -0.05 and p.x < 2.75 and absf(p.y) < 0.55

static func in_door(p: Vector2) -> bool:
	return p.x > 5.1 and p.x < 5.8 and p.y > -1.6 and p.y < -1.0

static func in_room(p: Vector2) -> bool:
	return HOUSE.has_point(p)

static func on_terrace(p: Vector2) -> bool:
	return TERRACE.has_point(p)

static func height(p: Vector2) -> float:
	if on_terrace(p) and p.x > 2.62:
		return 1.5
	if on_stairs(p) and p.x > 0.0:
		return minf(1.5, 1.5 / 8.0 * (floorf(p.x / 0.325) + 1.0))
	return smoothstep(-4.0, -7.0, p.x) * smoothstep(-0.6, -2.0, p.y) * 0.45

func _free(p: Vector2) -> bool:
	if on_stairs(p) or in_door(p):
		return true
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

func refresh() -> void:
	for j in H:
		for i in W:
			var p := pos(Vector2i(i, j))
			if on_stairs(p):
				grid.set_point_solid(Vector2i(i, j), not beam.stairs_whole())
			elif in_door(p):
				grid.set_point_solid(Vector2i(i, j), not beam.door_open())

func path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var a := nearest_free(from)
	var ids := grid.get_id_path(a, cell(to), true)
	var out := PackedVector2Array()
	for c in ids:
		out.append(pos(c))
	return smooth(out)

func reachable(from: Vector2, to: Vector2) -> bool:
	return not grid.get_id_path(nearest_free(from), nearest_free(to), false).is_empty()

func nearest_free(p: Vector2) -> Vector2i:
	var c := cell(p)
	if not grid.is_point_solid(c):
		return c
	var best := c
	var bd := INF
	for j in range(maxi(0, c.y - 5), mini(H, c.y + 6)):
		for i in range(maxi(0, c.x - 5), mini(W, c.x + 6)):
			var q := Vector2i(i, j)
			if not grid.is_point_solid(q) and pos(q).distance_to(p) < bd:
				bd = pos(q).distance_to(p)
				best = q
	return best

func smooth(p: PackedVector2Array) -> PackedVector2Array:
	if p.size() < 3:
		return p
	var out := PackedVector2Array([p[0]])
	var i := 0
	while i < p.size() - 1:
		var j := p.size() - 1
		while j > i + 1 and not _clear(p[i], p[j]):
			j -= 1
		out.append(p[j])
		i = j
	return out

func _clear(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 0.1)
	for k in n + 1:
		var q := a.lerp(b, float(k) / maxi(n, 1))
		if grid.is_point_solid(cell(q)):
			return false
	return true
