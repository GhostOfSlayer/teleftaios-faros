class_name Traces
extends Node3D
## Someone lives in this place, as long as the light is on it: a shadow on the wall that is gone when he
## comes near, steam from a cup, steps across the floor, a voice that breaks off. It touches no rule.
## Each place gives one of these to Night.add_traces:
##   at: a point of it that has to be lit          wall: z of the wall the shadows fall on
##   shadows: [[x, doing (see trace.gdshader), which way it faces, size, when: Callable]]
##   walks: [[Vector2...]]     steam: [Vector3]     loop: its voice, how loud: gain
##   room: Callable, is he inside?      company: the shadow stays with him instead of fleeing

const FAR := 1.7               # nobody lets him come nearer than this

var night: Night
var c := {}
var voice := 1.0               # how much of the voice is left
var rocking := 1.0             # the chair of Lenio
var company := false
var shadow: MeshInstance3D
var steam: MultiMeshInstance3D
var prints: Array[MeshInstance3D] = []
var ages: Array[float] = []
var seen := 0.0
var place := 0
var hidden := 0.0
var quiet := 0.0               # seconds he has stood still in there
var next_walk := 5.0
var walk := 0
var noticed := false


## Lenio, in the first night and in the last.
static func lenio(n: Night, room: Callable) -> Dictionary:
	return {at = Vector2(7.2, -2.7), wall = -4.09, room = room,
		shadows = [[8.15, 0, 1.0], [6.05, 2, -1.0], [7.75, 1, 1.0]],
		# from the hearth to the bed, from the bed to the door, and back
		walks = [[Vector2(8.7, -3.3), Vector2(7.4, -3.3), Vector2(6.2, -2.5)], [Vector2(6.2, -2.5), Vector2(5.7, -1.9), Vector2(5.45, -1.6)], [Vector2(5.5, -1.7), Vector2(6.6, -1.8), Vector2(7.1, -2.4), Vector2(7.3, -3.2)]],
		steam = [Vector3(8.06, 2.40, -2.40), Vector3(9.12, 2.02, -3.62)]}

func _init(n: Night, config: Dictionary) -> void:
	night = n
	c = config

func _ready() -> void:
	shadow = _sheet(Vector2(1.6, 2.0), 0)
	for i in 9:
		var p := _sheet(Vector2(0.10, 0.20) * c.get("foot", 1.0), 1)
		p.rotation_order = EULER_ORDER_YXZ
		p.visible = false
		prints.append(p)
		ages.append(99.0)
	if c.has("steam"):
		var from: Array[Vector3] = []
		from.assign(c.steam)
		steam = night._swarm(from, 7, "smoke")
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

func alive() -> bool:
	return night.beam.lit(c.at, 0.9) and night.wake >= 1.9 and night.dawn < 0.02 and visible

func _process(dt: float) -> void:
	var at := night.keeper.at
	var living := alive()
	var room: bool = c.room.call() if c.has("room") else at.distance_to(c.at) < c.get("near", 5.0)
	quiet = quiet + dt if room and not night.keeper.walking() else 0.0

	# from outside the voice is clear, at the door it breaks off, and it comes back if he stays still
	var want := 1.0 if at.distance_to(c.at) > c.get("hush", 3.4) and (not room or not c.has("room")) else 0.0
	if room and (quiet > 8.0 or night.state == Night.ENDING): want = 0.34
	if company: want = 1.0
	var was := voice
	voice = move_toward(voice, want, dt * (1.4 if want < voice else 0.16))
	if was > 0.75 and voice <= 0.75 and living: night.caption("cap_hush")

	if c.has("shadows"): _shadow(dt, at, living, room)

	# the rocking chair: she got up just now
	var near := at.distance_to(Vector2(6.95, -3.45))
	rocking = move_toward(rocking, 1.0 if living and near > 5.0 else 0.10, dt * (0.5 if near > 5.0 else 0.11))
	if steam: steam.material_override.set_shader_parameter("strength", clampf(night.wake - 1.0, 0.0, 1.0))

	# steps, when he has been still for a while
	next_walk -= dt
	if next_walk < 0.0 and c.has("walks"):
		next_walk = randf_range(15.0, 24.0)
		if living and quiet > 2.0 and night.state == Night.PLAY: _cross(c.walks[walk])
		else: next_walk = 3.0
	for i in prints.size():
		ages[i] += dt
		prints[i].visible = ages[i] < 5.0
		if prints[i].visible: prints[i].material_override.set_shader_parameter("seen", smoothstep(0.0, 0.25, ages[i]) * (1.0 - smoothstep(1.2, 5.0, ages[i])))

func _open(i: int, at: Vector2) -> bool:         # this shadow may be there now
	var s: Array = c.shadows[i]
	return night.beam.lit(Vector2(s[0], c.wall), 0.93) and (company or absf(at.x - s[0]) > FAR) and (s.size() < 5 or s[4].call())

func _shadow(dt: float, at: Vector2, living: bool, room: bool) -> void:
	var free := living and _open(place, at)
	seen = move_toward(seen, 1.0 if free and hidden <= 0.0 else 0.0, dt * (0.9 if not free else 0.45))
	hidden -= dt
	if seen <= 0.0 and hidden <= 0.0 and not free:
		hidden = 2.5
		for i in c.shadows.size():
			place = (place + 1) % c.shadows.size()
			if _open(place, at): break
	var s: Array = c.shadows[place]
	var size: float = s[3] if s.size() > 3 else 1.0
	shadow.position = Vector3(s[0], c.get("y", 1.5) + size, c.wall)
	shadow.scale = Vector3(s[2] * size, size, 1.0)
	shadow.visible = seen > 0.001
	shadow.material_override.set_shader_parameter("seen", smoothstep(0.0, 1.0, seen))
	shadow.material_override.set_shader_parameter("doing", int(s[1]))
	var look := room and seen > 0.35 and night.at_rope == ""
	if look: night.notice = Vector3(s[0], c.get("y", 1.5) + 1.4 * size, c.wall)
	elif noticed: night.notice = Vector3.INF
	noticed = look

func _cross(way: Array) -> void:
	walk = (walk + 1) % (c.walks as Array).size()
	var steps: Array[Transform3D] = []
	var left := 0.0
	for i in way.size() - 1:
		var a: Vector2 = way[i]
		var b: Vector2 = way[i + 1]
		var d := (b - a).normalized()
		while left < a.distance_to(b) and steps.size() < prints.size():
			var p: Vector2 = a + d * left + d.orthogonal() * (0.075 if steps.size() % 2 else -0.075) * c.get("foot", 1.0)
			steps.append(Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.y)) * Basis(Vector3.RIGHT, -PI / 2), Vector3(p.x, night.nav.height(p) + 0.043, p.y)))
			left += 0.42 * c.get("foot", 1.0)
		left -= a.distance_to(b)
	var tw := create_tween()
	for i in steps.size():
		tw.tween_callback(func() -> void:
			if not night.beam.lit(Vector2(steps[i].origin.x, steps[i].origin.z), 0.95): return
			prints[i].transform = steps[i]
			ages[i] = 0.0
			night.play(("step_stone%d" if night.nav.stone(Vector2(steps[i].origin.x, steps[i].origin.z)) else "step_grass%d") % (i % 3), -21.0, 1.35))
		tw.tween_interval(0.46)
