class_name Keeper
extends Node3D
## The lighthouse keeper: an old man who walks with some weight, looks at what interests him
## and stands differently in every place. He carries a lantern, unless his hands are busy.

signal arrived
signal stepped(stone: bool)

const SPEED := 2.3
const HAND_R := Vector3(0.16, -0.27, 0.15)      # from the shoulder, when the arm hangs
const HAND_L := Vector3(-0.105, -0.30, 0.035)
const HEAD_AT := Vector3(0, 0.88, 0)
const CAP_AT := Vector3(0, 0.18, 0)
## body: how far he bends and sinks; head: down and to the side; r, l: how each arm turns at the shoulder (forward and up is negative x)
const POSES := {
	plain = {bend = 0.0, sink = 0.0, nod = 0.0, r = Vector3.ZERO, l = Vector3.ZERO, cap = 0.0},
	rope = {bend = 0.08, sink = 0.0, nod = -0.10, r = Vector3(0.12, 0, 0.05), l = Vector3(-1.75, 0.25, 0.20), cap = 0.0},
	read = {bend = 0.10, sink = 0.01, nod = 0.42, r = Vector3(-0.35, 0, 0), l = Vector3(-1.15, 0.45, 0.10), cap = 0.0},
	crouch = {bend = 0.34, sink = 0.20, nod = 0.12, r = Vector3(0.30, 0, 0.15), l = Vector3(-1.15, 0.05, 0.12), cap = 0.0},
	pupil = {bend = -0.05, sink = 0.0, nod = -0.14, r = Vector3(0.05, 0, 0), l = Vector3(0.75, 0.9, 0.35), cap = 0.0},     # straight, a hand behind his back
	guest = {bend = 0.03, sink = 0.0, nod = 0.04, r = Vector3(0.08, 0, 0.05), l = Vector3(-0.55, 0.75, 0.0), cap = 0.0},     # a hand on his heart, as one greets a full room
	prayer = {bend = 0.09, sink = 0.0, nod = 0.30, r = Vector3(0.10, 0, 0.05), l = Vector3(-0.95, 0.75, 0.10), cap = 1.0},
	push = {bend = 0.30, sink = 0.04, nod = -0.18, r = Vector3(-1.25, 0, 0), l = Vector3(-1.35, 0.1, 0), cap = 0.0},
	sit = {bend = 0.02, sink = 0.0, nod = -0.05, r = Vector3(-0.45, 0, 0.10), l = Vector3(-0.85, 0.15, 0.0), cap = 0.0},
}

var nav: Nav
var body: MeshInstance3D
var head: MeshInstance3D
var cap: MeshInstance3D
var arm_r: MeshInstance3D
var arm_l: MeshInstance3D
var lantern: MeshInstance3D
var boots: Array[MeshInstance3D] = []
var glow: OmniLight3D
var route := PackedVector2Array()
var at := Vector2.ZERO
var gait := 0.0
var pace := 0.0
var last_step := 0
var sitting := false
var riding := false           # on something that moves with the water
var pose := ""
var interest := Vector3.INF   # what he looks at, in the world
var busy := false             # something is in his left hand
var work := 0.0               # how far the rope has run through his hand
var now: Dictionary = POSES.plain.duplicate()
var gaze := Vector2.ZERO      # yaw and pitch of the head
var swing := Vector2.ZERO     # the lantern hangs, and goes on after he has stopped
var swing_v := Vector2.ZERO
var was_pace := 0.0
var was_turn := 0.0
var still_for := 0.0
var carry := 0.0


func place(p: Vector2, facing: float) -> void:
	at = p
	rotation.y = facing
	was_turn = facing
	position = Vector3(p.x, nav.height(p), p.y)

func walk(p: PackedVector2Array) -> void:
	sitting = false
	route = p
	if route.size() > 1:
		route.remove_at(0)
	if route.is_empty():
		arrived.emit.call_deferred()

func walking() -> bool:
	return not route.is_empty()

func hand() -> Vector3:        # where what he carries is held, in the world
	return global_transform * (body.transform * (arm_l.position + arm_l.basis * (HAND_L + Vector3(0, -0.03, 0.03))))

func _process(dt: float) -> void:
	var done := false
	if not route.is_empty():
		var left := SPEED * dt * lerpf(0.55, 1.0, pace) * (1.0 + 0.16 * cos(2.0 * gait + 0.6))      # each step carries him, then he waits for the next
		while left > 0.0 and not route.is_empty():
			var to := route[0] - at
			var d := to.length()
			if d <= left:
				at = route[0]
				route.remove_at(0)
				left -= d
			else:
				at += to / d * left
				rotation.y = lerp_angle(rotation.y, atan2(to.x, to.y), 1.0 - exp(-7.0 * dt))
				left = 0.0
		done = route.is_empty()
		gait += dt * 7.6
	pace = move_toward(pace, 1.0 if walking() else 0.0, dt * 4.0)
	still_for = 0.0 if walking() else still_for + dt
	if not sitting:
		position = Vector3(at.x, nav.height(at) if riding else lerpf(position.y, nav.height(at), 1.0 - exp(-16.0 * dt)), at.y)
	_move(dt)
	var n := floori(gait / PI)
	if n != last_step and walking():
		last_step = n
		stepped.emit(nav.stone(at))
	if done:
		arrived.emit()

func _move(dt: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var s := sin(gait)
	var c := cos(gait)
	var turn := angle_difference(was_turn, rotation.y) / maxf(dt, 0.001)
	was_turn = rotation.y

	# he comes into a pose slowly and leaves it as soon as he walks
	var want: Dictionary = POSES.get("sit" if sitting else pose if pace < 0.4 else "", POSES.plain)
	var k := 1.0 - exp(-(3.2 if pace < 0.4 else 9.0) * dt)
	for key: String in now: now[key] = lerp(now[key], want[key], k)
	var rest := (1.0 - pace) * smoothstep(3.0, 7.0, still_for) * (0.0 if sitting else 1.0)      # after a while he shifts his weight
	var lean := rest * 0.035 * sin(t * 0.31)
	var breath := sin(t * 1.5)

	body.position = Vector3(0.025 * c * pace + lean * 0.8, (s * s - 0.55) * 0.045 * pace + 0.005 * breath - now.sink, 0.0)
	body.rotation = Vector3(0.085 * pace + now.bend + 0.02 * s * s * pace, 0.07 * s * pace, 0.075 * c * pace + clampf(-turn * 0.03, -0.09, 0.09) * pace - lean)
	body.scale = Vector3(1.0 + 0.006 * breath, 1.0 + 0.004 * breath, 1.0 + 0.010 * breath)
	for i in 2:
		var q := s if i == 0 else -s
		var up := maxf(0.0, c * (1.0 if i == 0 else -1.0))
		boots[i].position = Vector3(-0.085 if i == 0 else 0.085, up * 0.075 * pace, 0.02 + q * 0.16 * pace - now.sink * 0.3 * i)
		boots[i].rotation.x = (0.45 * maxf(0.0, -q) * up - 0.25 * maxf(0.0, q) * up) * pace
		boots[i].visible = not sitting

	# where he looks: at what interests him if it is not behind him, else ahead; now and then he glances aside
	var look := Vector2(0.45 * rest * smoothstep(0.55, 0.9, sin(t * 0.23)) - 0.35 * rest * smoothstep(0.6, 0.95, sin(t * 0.17 + 2.0)), 0.0)
	if interest != Vector3.INF:
		var d := to_local(interest) - HEAD_AT
		var yaw := atan2(d.x, d.z)
		if absf(yaw) < 2.1: look = Vector2(clampf(yaw, -1.05, 1.05), clampf(-atan2(d.y, Vector2(d.x, d.z).length()), -0.55, 0.45) * 0.8)
	gaze = gaze.lerp(look, 1.0 - exp(-3.4 * dt))
	head.position = HEAD_AT
	head.rotation = Vector3(gaze.y + now.nod - body.rotation.x * 0.7, gaze.x - body.rotation.y, -body.rotation.z * 0.6 + 0.06 * gaze.x)

	arm_r.rotation = now.r + Vector3(-0.16 * s * pace, 0, 0.03 * breath * (1.0 - pace))
	carry = move_toward(carry, float(busy), dt * 3.0)
	arm_l.rotation = (now.l + Vector3(0.42 * s * pace, 0, 0)).lerp(Vector3(-0.95 + 0.05 * s * pace, 0.25, 0.05), carry)
	if pose == "rope": arm_l.rotation += Vector3(0.38 * sin(work * 5.0), 0, 0.22 * cos(work * 5.0)) * (1.0 - pace)
	elif pose == "crouch": arm_l.rotation.x += 0.16 * sin(t * 3.4) * (1.0 - pace)      # stroking
	var hand := arm_l.position + arm_l.basis * HAND_L
	cap.transform = head.transform * Transform3D(Basis.IDENTITY, CAP_AT)
	if now.cap > 0.001:
		cap.position = cap.position.lerp(hand + Vector3(0.05, 0.02, 0.10), smoothstep(0.0, 1.0, now.cap)) + Vector3(0, 0.0, 0.16 * sin(PI * now.cap))
		cap.rotation = cap.rotation.lerp(Vector3(1.1, 0.3, 0.0), now.cap)

	# the lantern is a pendulum
	swing_v += (Vector2(-(pace - was_pace) / maxf(dt, 0.001) * 0.9 + 1.5 * s * pace, 1.3 * c * pace - turn * 0.5) - swing * 42.0 - swing_v * 2.6) * minf(dt, 0.05)
	was_pace = pace
	swing = (swing + swing_v * minf(dt, 0.05)).limit_length(0.8)
	lantern.position = body.transform * (arm_r.position + arm_r.basis * HAND_R)
	lantern.rotation = Vector3(swing.x + 0.02 * sin(t * 1.1), 0, swing.y)
	glow.position = lantern.position + Vector3(0, 0.15, 0.3)
	glow.light_energy = 1.15 + 0.10 * sin(t * 7.3) * sin(t * 3.1)
