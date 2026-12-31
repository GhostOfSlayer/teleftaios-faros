class_name Traces
extends Node3D
## Someone lives in this house, as long as the light is on it: a shadow on the wall that is gone when he
## comes near, a chair still rocking, steam from a cup, steps across the floor, a song that breaks off.
## It touches no rule. To take it out: remove the lines with "traces" in night1.gd.

const Y := 1.5                               # the floor, as in blender/build_island.py
const WALL := -4.09
const ROOM := Vector2(7.2, -2.7)
## where her shadow falls on the wall, and what she is doing there
const PLACES: Array[Vector2] = [Vector2(8.15, 0), Vector2(6.05, 2), Vector2(7.75, 1)]
## from the hearth to the bed, from the bed to the door, and back
const WALKS: Array[Array] = [[Vector2(8.7, -3.3), Vector2(7.4, -3.3), Vector2(6.2, -2.5)], [Vector2(6.2, -2.5), Vector2(5.7, -1.9), Vector2(5.45, -1.6)], [Vector2(5.5, -1.7), Vector2(6.6, -1.8), Vector2(7.1, -2.4), Vector2(7.3, -3.2)]]

var night: Night
var voice := 1.0               # how much of her song is left
var rocking := 1.0
var shadow: MeshInstance3D
var steam: MultiMeshInstance3D
var prints: Array[MeshInstance3D] = []
var ages: Array[float] = []
var seen := 0.0
var place := 0
var hidden := 0.0
var quiet := 0.0               # seconds he has stood still in the room
var next_walk := 5.0
var walk := 0


func _init(n: Night) -> void:
	night = n

func _ready() -> void:
	shadow = _sheet(Vector2(1.6, 2.0), 0)
	shadow.position.z = WALL
	for i in 9:
		var p := _sheet(Vector2(0.10, 0.20), 1)
		p.rotation_order = EULER_ORDER_YXZ
		prints.append(p)
		ages.append(99.0)
	steam = night._swarm([Vector3(8.06, Y + 0.90, -2.40), Vector3(9.12, Y + 0.52, -3.62)] as Array[Vector3], 7, "smoke")
	steam.material_override.set_shader_parameter("size", 0.30)
	steam.material_override.set_shader_parameter("tint", Vector3(1.0, 0.92, 0.80))
	add_child(steam)

func _sheet(size: Vector2, kind: int) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = QuadMesh.new()
	m.mesh.size = size
	m.material_override = night._shader("trace")
	m.material_override.set_shader_parameter("kind", kind)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m

func _process(dt: float) -> void:
	var at := night.keeper.at
	var alive := night.beam.lit(ROOM, 0.9) and night.wake >= 1.9 and night.dawn < 0.02
	var room: bool = night.inside()
	quiet = quiet + dt if room and not night.keeper.walking() else 0.0

	# her song: from outside it is clear, at the door it breaks off, and it comes back if he stays still
	var far := at.distance_to(ROOM)
	var want := 1.0 if far > 3.4 and not room else 0.0
	if room and (quiet > 8.0 or night.state == Night.ENDING): want = 0.34
	voice = move_toward(voice, want, dt * (1.4 if want < voice else 0.16))

	# her shadow keeps its distance
	var x := PLACES[place].x
	var free := alive and absf(at.x - x) > 1.7 and night.beam.lit(Vector2(x, WALL), 0.93)
	seen = move_toward(seen, 1.0 if free and hidden <= 0.0 else 0.0, dt * (0.9 if not free else 0.45))
	hidden -= dt
	if seen <= 0.0 and hidden <= 0.0 and not free:
		hidden = 2.5
		for i in PLACES.size():
			place = (place + 1) % PLACES.size()
			if absf(at.x - PLACES[place].x) > 1.9 and night.beam.lit(Vector2(PLACES[place].x, WALL), 0.93): break
	shadow.position.x = PLACES[place].x
	shadow.position.y = Y + 1.0
	shadow.scale.x = -1.0 if PLACES[place].x < 7.0 else 1.0
	shadow.visible = seen > 0.001
	shadow.material_override.set_shader_parameter("seen", smoothstep(0.0, 1.0, seen))
	shadow.material_override.set_shader_parameter("doing", int(PLACES[place].y))
	night.notice = Vector3(shadow.position.x, Y + 1.4, WALL) if room and seen > 0.35 and night.at_rope == "" else Vector3.INF

	# the rocking chair: she got up just now
	var near := at.distance_to(Vector2(6.95, -3.45))
	rocking = move_toward(rocking, 1.0 if alive and near > 5.0 else 0.10, dt * (0.5 if near > 5.0 else 0.11))
	steam.material_override.set_shader_parameter("strength", clampf(night.wake - 1.0, 0.0, 1.0))

	# steps, when he has been still for a while
	next_walk -= dt
	if next_walk < 0.0:
		next_walk = randf_range(15.0, 24.0)
		if alive and quiet > 2.0 and night.state == Night.PLAY: _cross(WALKS[walk])
		else: next_walk = 3.0
	for i in prints.size():
		ages[i] += dt
		prints[i].visible = ages[i] < 5.0
		if prints[i].visible: prints[i].material_override.set_shader_parameter("seen", smoothstep(0.0, 0.25, ages[i]) * (1.0 - smoothstep(1.2, 5.0, ages[i])))

func _cross(way: Array) -> void:
	walk = (walk + 1) % WALKS.size()
	var steps: Array[Transform3D] = []
	var left := 0.0
	for i in way.size() - 1:
		var a: Vector2 = way[i]
		var b: Vector2 = way[i + 1]
		var d := (b - a).normalized()
		while left < a.distance_to(b) and steps.size() < prints.size():
			var p := a + d * left + d.orthogonal() * (0.075 if steps.size() % 2 else -0.075)
			steps.append(Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.y)) * Basis(Vector3.RIGHT, -PI / 2), Vector3(p.x, Y + 0.043, p.y)))
			left += 0.42
		left -= a.distance_to(b)
	var tw := create_tween()
	for i in steps.size():
		tw.tween_callback(func() -> void:
			if not night.beam.lit(Vector2(steps[i].origin.x, steps[i].origin.z), 0.95): return
			prints[i].transform = steps[i]
			ages[i] = 0.0
			night.play("step_stone%d" % (i % 3), -21.0, 1.35))
		tw.tween_interval(0.46)
