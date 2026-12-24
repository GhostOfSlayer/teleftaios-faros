class_name Nav
extends RefCounted
## Walkable grid of one night's land. Each land says what is free, how high it is, and
## which cells are gates: places that open and close with the light.

const CELL := 0.2

var beam: Beam
var grid := AStarGrid2D.new()
var x0 := 0.0
var z0 := 0.0
var w := 0
var h := 0
var levels: Array[float] = [0.0]      # heights a tap can mean, from the top down
var gates: Array[Vector3i] = []       # cell x, cell y, gate
var last_state := -1


func _init(b: Beam) -> void:
	beam = b

func build(area: Rect2) -> void:
	x0 = area.position.x
	z0 = area.position.y
	w = int(area.size.x / CELL) + 1
	h = int(area.size.y / CELL) + 1
	grid.region = Rect2i(0, 0, w, h)
	grid.cell_size = Vector2(CELL, CELL)
	grid.offset = Vector2(x0, z0)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for j in h:
		for i in w:
			var p := pos(Vector2i(i, j))
			var g := gate(p)
			if g > 0:
				gates.append(Vector3i(i, j, g))
			grid.set_point_solid(Vector2i(i, j), g > 0 or not walkable(p))
	refresh()

# ---- what each land answers

func walkable(_p: Vector2) -> bool:
	return true

func height(_p: Vector2) -> float:
	return 0.0

func gate(_p: Vector2) -> int:
	return 0

func open(_gate: int, _p: Vector2) -> bool:
	return true

func state() -> int:                  # changes whenever a gate may have changed
	return 0

func stone(_p: Vector2) -> bool:      # what the steps sound like
	return false

func within(_p: Vector2) -> bool:     # taps outside do nothing
	return true

# ---- the grid

func update() -> void:
	if state() != last_state:
		refresh()

func refresh() -> void:
	last_state = state()
	for g in gates:
		var c := Vector2i(g.x, g.y)
		grid.set_point_solid(c, not open(g.z, pos(c)))

func pos(c: Vector2i) -> Vector2:
	return Vector2(x0 + c.x * CELL, z0 + c.y * CELL)

func cell(p: Vector2) -> Vector2i:
	return Vector2i(clampi(roundi((p.x - x0) / CELL), 0, w - 1), clampi(roundi((p.y - z0) / CELL), 0, h - 1))

func path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for c in grid.get_id_path(nearest_free(from), cell(to), true):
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
	for j in range(maxi(0, c.y - 5), mini(h, c.y + 6)):
		for i in range(maxi(0, c.x - 5), mini(w, c.x + 6)):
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
		if grid.is_point_solid(cell(a.lerp(b, float(k) / maxi(n, 1)))):
			return false
	return true
