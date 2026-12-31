class_name Land3
extends Nav
## The cove. In the light the sea is as low as it once was, and one can walk on its bed.
## In the dark it is high, and lifts whatever floats. The log to the chapel is chained to the bed at one
## end and has barrels at the other, so it is a way up only when the edge of the light falls across it.

const TOP := 0.35
const BED := -1.7
const HIGH := -0.1                         # the sea now
const LOW := -2.0                          # the sea then
const ISLES: Array[Array] = [              # centre x, z, half size, slope; the same as in build_cove.py
	[0.0, -2.5, 5.4, 4.2, 1.7], [10.5, -2.0, 0.8, 1.0, 0.4], [20.6, -2.2, 4.0, 3.0, 0.6], [-16.3, -2.2, 3.8, 2.8, 0.4]]
const FL := 0.5                            # chapel floor
const RAFT := Vector2(-11.25, -1.2)        # where the raft meets the rock
const PUSH := 1.0                          # how far one push takes it
const PUSHES := 2                          # pushes from where it lies to under the rock
const LOG := Vector2(11.75, 0.3)           # its chained end; the same as in build_cove.py
const LOG_FOOT := BED + 0.25
const LOG_UP := 0.322                      # its slope with the barrels afloat, and with the sea gone
const LOG_LOW := -0.113
const BARRELS := Vector2(15.95, 0.3)
const LOG_DRY := Vector2(14.4, 0.3)        # up to here it would be under the water of now
const SMALL_LOG := Vector2(9.0, 1.65)        # the same as the long one, small, where nothing depends on it
const SMALL_END := Vector2(7.15, 1.65)
const NOTE := Vector2(20.13, -4.0)
const VOTIVE := Vector2(20.9, -3.4)
const LETTER := Vector2(-15.35, -1.45)
const BLOCKS: Array[Rect2] = [
	Rect2(-3.2, -6.5, 3.0, 2.1), Rect2(1.2, -4.95, 2.7, 0.6), Rect2(1.9, -3.65, 1.1, 0.6), Rect2(-0.95, -2.2, 1.95, 0.85),
	Rect2(4.1, 0.3, 0.6, 0.4), Rect2(-4.7, 0.3, 0.6, 0.4), Rect2(9.8, -2.95, 0.6, 0.4), Rect2(17.2, -1.2, 0.6, 0.4), Rect2(-14.0, -3.1, 0.6, 0.4),
	Rect2(-18.95, -2.65, 4.9, 1.95), Rect2(18.75, -4.6, 0.6, 2.0), Rect2(19.7, -4.8, 0.95, 0.75), Rect2(20.9, -1.6, 1.6, 0.65), Rect2(21.1, -4.9, 1.5, 0.75),
	Rect2(6.8, 1.35, 2.3, 0.6)]              # the small log
const ROUNDS: Array[Vector3] = [
	Vector3(4.3, -4.9, 0.4), Vector3(-4.4, -2.9, 0.18), Vector3(4.6, -2.4, 0.18), Vector3(-0.4, 0.9, 0.18), Vector3(18.4, -1.55, 0.25), Vector3(20.6, -1.35, 0.22),
	Vector3(17.9, 0.3, 0.18), Vector3(23.6, -3.8, 0.4), Vector3(-19.1, -3.6, 0.4), Vector3(-13.2, -4.2, 0.3), Vector3(-13.3, 0.15, 0.18), Vector3(-18.8, 0.1, 0.18)]
enum { WET = 1, RAFT_GATE = 2, LOG_GATE = 3 }

var raft_y := HIGH
var raft_x := RAFT.x + PUSH * PUSHES       # it lies short of the rock
var log_slope := LOG_UP


func _init(b: Beam) -> void:
	super(b)
	levels = [TOP + 0.1, 0.0, -0.9, BED]
	build(Rect2(-20.2, -6.8, 44.8, 10.0))

static func land(p: Vector2) -> float:
	var bed := BED - 1.9 * smoothstep(11.9, 12.5, p.x) * (1.0 - smoothstep(15.6, 16.3, p.x))
	var out := bed
	for i in ISLES:
		var d := Vector2(maxf(absf(p.x - i[0]) - i[2], 0), maxf(absf(p.y - i[1]) - i[3], 0)).length() / float(i[4])
		if d < 1.0:
			out = maxf(out, bed + (TOP - BED) * (1.0 - smoothstep(0.0, 1.0, d)))
	return minf(out, TOP)

static func on_steps(p: Vector2) -> bool:      # cut in the middle rock
	return p.x > 10.7 and p.x < 11.35 and p.y > -1.2 and p.y < 1.05

func on_raft(p: Vector2) -> bool:
	return absf(p.x - raft_x) < 0.95 and absf(p.y - RAFT.y) < 0.8

static func raft_track(p: Vector2) -> bool:    # every cell the raft may ever cover
	return p.x > RAFT.x - 0.95 and p.x < RAFT.x + PUSH * PUSHES + 0.95 and absf(p.y - RAFT.y) < 0.8

func raft_docked() -> bool:
	return raft_x < RAFT.x + 0.05

static func on_log(p: Vector2) -> bool:
	return p.x > 11.65 and p.x < 16.65 and absf(p.y - LOG.y) < 0.25

static func in_chapel(p: Vector2) -> bool:
	return p.x > 18.9 and p.x < 22.5 and p.y > -4.8 and p.y < -1.8

func raft_down() -> bool:
	return beam.lit(Vector2(raft_x, RAFT.y), 1.0)

func log_up() -> bool:                         # the sea has the barrels
	return beam.dist(BARRELS) > 1.02

func log_dry() -> bool:
	return beam.lit(LOG, 0.94) and beam.lit(LOG_DRY, 0.94)

func log_ready() -> bool:
	return log_up() and log_dry() and log_slope > LOG_UP - 0.05

func state() -> int:
	return int(beam.x * 12.0) * 8 + int(raft_down()) + 2 * int(log_ready()) + 4 * int(beam.on > 0.98)

func gate(p: Vector2) -> int:
	if raft_track(p):
		return RAFT_GATE
	if on_log(p) and land(p) < TOP - 0.02:
		return LOG_GATE
	if on_steps(p):
		return WET
	var y := land(p)
	if y >= -0.12:
		return 0
	# the shore slopes gently, the rocks are too steep to climb
	var bare := y > BED - 0.05 and (y < BED + 0.05 or absf(p.x) < 7.3)
	return WET if bare and p.x < 12.1 and p.x > -12.1 and p.y > -4.6 and p.y < 2.9 else 0

func open(g: int, p: Vector2) -> bool:
	match g:
		RAFT_GATE:                            # the raft is always steady; where it is not, this is sea bed
			if on_raft(p): return true
		LOG_GATE: return log_ready()
	return beam.lit(p, 0.94) and not _raft_side(p)

func _raft_side(p: Vector2) -> bool:           # nobody climbs a raft that floats above their head
	return not raft_down() and absf(p.x - raft_x) < 1.3 and absf(p.y - RAFT.y) < 1.15

func refresh() -> void:
	super()
	# the raft meets the rock when it is high, and the sea bed when it is low
	for j in range(cell(Vector2(0, -2.2)).y, cell(Vector2(0, -0.2)).y + 1):
		for i in range(cell(Vector2(-12.5, 0)).x, cell(Vector2(-12.0, 0)).x + 1):
			var p := pos(Vector2i(i, j))
			if p.x < -12.15:
				grid.set_point_solid(Vector2i(i, j), not raft_docked() or raft_down() or absf(p.y - RAFT.y) > 0.6)

func stone(p: Vector2) -> bool:
	return in_chapel(p) or on_raft(p) or on_log(p) or on_steps(p)

func within(p: Vector2) -> bool:
	return absf(p.x - 2.2) < 23.0 and p.y > -7.0 and p.y < 3.4

func height(p: Vector2) -> float:
	if on_raft(p):
		return raft_y + 0.24
	if p.x > -12.6 and p.x < -12.1 and absf(p.y - RAFT.y) < 0.8:
		return TOP                          # the step from the raft to the rock
	if on_log(p) and land(p) < TOP - 0.02:
		return LOG_FOOT + (p.x - LOG.x) * tan(log_slope) + 0.22
	if on_steps(p):
		return minf(TOP, BED + (TOP - BED) * (floorf((1.0 - p.y) / 0.3) + 1.0) / 7.0)
	if Rect2(18.55, -5.1, 4.3, 3.55).has_point(p):
		return FL
	return land(p)

func walkable(p: Vector2) -> bool:
	for b in BLOCKS:
		if b.has_point(p):
			return false
	for r in ROUNDS:
		if p.distance_to(Vector2(r.x, r.y)) < r.z:
			return false
	if Rect2(18.55, -5.2, 4.3, 3.5).has_point(p):
		if p.x > 19.3 and p.x < 19.95 and p.y > -2.3:
			return true                     # the doorway
		return Rect2(19.05, -4.6, 3.35, 2.35).has_point(p)
	return land(p) >= -0.12 and p.x > -19.9 and p.x < 24.3 and p.y > -6.4 and (land(p) > TOP - 0.1 or absf(p.x) < 7.3)
