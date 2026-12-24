class_name Keeper
extends Node3D
## The lighthouse keeper: walks along a path, sways, carries a lantern.

signal arrived
signal stepped(stone: bool)

const SPEED := 2.3

var nav: Nav
var body: MeshInstance3D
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


func place(p: Vector2, facing: float) -> void:
	at = p
	rotation.y = facing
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

func _process(dt: float) -> void:
	var done := false
	if not route.is_empty():
		var left := SPEED * dt * lerpf(0.6, 1.0, pace)
		while left > 0.0 and not route.is_empty():
			var to := route[0] - at
			var d := to.length()
			if d <= left:
				at = route[0]
				route.remove_at(0)
				left -= d
			else:
				at += to / d * left
				rotation.y = lerp_angle(rotation.y, atan2(to.x, to.y), 1.0 - exp(-9.0 * dt))
				left = 0.0
		done = route.is_empty()
		gait += dt * 8.2
	pace = move_toward(pace, 1.0 if walking() else 0.0, dt * 5.0)
	if not sitting:
		position = Vector3(at.x, nav.height(at) if riding else lerpf(position.y, nav.height(at), 1.0 - exp(-16.0 * dt)), at.y)
	var t := Time.get_ticks_msec() / 1000.0
	var s := sin(gait)
	body.position.y = absf(s) * 0.035 * pace + 0.006 * sin(t * 1.7)
	body.rotation = Vector3(0.05 * pace, 0.05 * s * pace, 0.045 * cos(gait) * pace)
	for i in 2:
		var k := s if i == 0 else -s
		boots[i].position = Vector3(-0.085 if i == 0 else 0.085, maxf(0.0, cos(gait) * (1.0 if i == 0 else -1.0)) * 0.07 * pace, 0.02 + k * 0.15 * pace)
		boots[i].visible = not sitting
	lantern.position = body.position + Vector3(0.33, 0.47, 0.15)
	lantern.rotation = Vector3(0.22 * sin(gait + 0.7) * pace + 0.03 * sin(t * 1.1), 0, 0.10 * cos(gait) * pace)
	glow.light_energy = 1.15 + 0.10 * sin(t * 7.3) * sin(t * 3.1)
	var n := floori(gait / PI)
	if n != last_step and walking():
		last_step = n
		stepped.emit(nav.stone(at))
	if done:
		arrived.emit()
