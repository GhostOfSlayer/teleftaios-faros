extends SceneTree
## Walks every position of the light and checks that the player can always finish.
## Run: godot --headless --path game --script ../tools/test_rules.gd

const STEP := 0.2

func _init() -> void:
	var beam := Beam.new()
	beam.on = 1.0
	var nav := Nav.new(beam)
	var rope_a := Vector2(-1.0, 1.75)
	var rope_b := Vector2(6.5, -3.15)
	var yard := Vector2(4.0, 0.3)
	var fails := 0
	var solve := []
	var locked := []
	var read := []
	var n := int((Beam.MAX_X - Beam.MIN_X) / STEP)
	for i in n + 1:
		beam.unbolted = false
		beam.move_to(Beam.MIN_X + i * STEP)
		nav.refresh()
		if beam.stairs_whole() and nav.reachable(rope_a, rope_b): solve.append(beam.x)
		if beam.stairs_whole() and beam.door_whole(): locked.append(beam.x)
		if beam.lit(Beam.LETTER) and beam.lit(Beam.CHAIR): read.append(beam.x)
		# outside, the light can only be moved from rope A, so rope A must always be reachable from the ground
		for p: Vector2 in [Vector2(-7.2, -0.1), Vector2(-0.4, 0), Vector2(-2.75, 2.1), Vector2(8, 2.5), Vector2(-3, -2.4)]:
			if not nav.reachable(p, rope_a): fails += 1; print("cut off on the ground at ", p, " light ", beam.x)
		# inside, one can always open the door and come back in
		if not beam.door_gone(): beam.unbolted = true
		nav.refresh()
		if not nav.reachable(rope_b, yard) or not nav.reachable(yard, rope_b): fails += 1; print("cut off on the terrace, light ", beam.x)
		if beam.stairs_whole() and not nav.reachable(yard, rope_a): fails += 1; print("stairs do not lead down, light ", beam.x)
		for s: Vector2 in [Vector2(8.2, -1.75), Vector2(9.35, -1.9), Vector2(7.75, -3.35)]:
			if not nav.reachable(rope_b, s): fails += 1; print("cannot reach ", s)
	beam.unbolted = false
	beam.move_to(Beam.START_X)
	nav.refresh()
	if nav.reachable(rope_a, rope_b): fails += 1; print("the puzzle is open from the start")
	if not (beam.stairs_whole() and beam.door_whole()): fails += 1; print("the first view should show stairs and door whole")
	if solve.is_empty():
		print("there is no way in")
		quit(1)
		return
	print("way in: %.1f..%.1f  locked: %.1f..%.1f  table lit: %.1f..%.1f" % [solve.min(), solve.max(), locked.min(), locked.max(), read.min(), read.max()])
	print("FAILED %d" % fails if fails else "all rules hold")
	quit(1 if fails else 0)
