extends SceneTree
## Walks every position of the light on every night and checks that the player can always finish.
## Run: godot --headless --path game --script ../tools/test_rules.gd

var fails := 0

func bad(what: String) -> void:
	fails += 1
	print("  WRONG ", what)

func sweep(beam: Beam, nav: Nav, lo: float, hi: float, f: Callable, step := 0.1) -> void:
	for i in int((hi - lo) / step) + 1:
		beam.x = lo + i * step
		nav.refresh()
		f.call()

func span(a: Array) -> String:
	return "never" if a.is_empty() else "%.1f..%.1f" % [a.min(), a.max()]

func _init() -> void:
	night1()
	night2()
	night3()
	night4_rock()
	night4()
	print("FAILED %d" % fails if fails else "all rules hold")
	quit(1 if fails else 0)

func night1() -> void:
	var beam := Beam.new()
	beam.on = 1.0
	var nav := Land1.new(beam)
	var rope_a := Vector2(-1.0, 1.75)
	var rope_b := Vector2(6.5, -3.15)
	var yard := Vector2(4.0, 0.3)
	var solve := []
	var locked := []
	var table := []
	sweep(beam, nav, -4.5, 15.0, func() -> void:
		nav.unbolted = false
		nav.refresh()
		if nav.stairs_whole() and nav.reachable(rope_a, rope_b): solve.append(beam.x)
		if nav.stairs_whole() and nav.door_whole(): locked.append(beam.x)
		if beam.lit(Land1.LETTER) and beam.lit(Land1.CHAIR): table.append(beam.x)
		# outside, the light can only be moved from the ground, so that rope must always be reachable
		for p: Vector2 in [Vector2(-7.2, -0.1), Vector2(-0.4, 0), Vector2(-2.75, 2.1), Vector2(8, 2.5), Vector2(-3, -2.4)]:
			if not nav.reachable(p, rope_a): bad("night 1 ground cut off at %s, light %.1f" % [p, beam.x])
		# inside, one can always open the door and come back in
		if not nav.door_gone(): nav.unbolted = true
		nav.refresh()
		if not nav.reachable(rope_b, yard) or not nav.reachable(yard, rope_b): bad("night 1 terrace cut off, light %.1f" % beam.x)
		if nav.stairs_whole() and not nav.reachable(yard, rope_a): bad("night 1 stairs, light %.1f" % beam.x)
		for s: Vector2 in [Vector2(8.2, -1.75), Vector2(9.35, -1.9), Vector2(7.75, -3.35)]:
			if not nav.reachable(rope_b, s): bad("night 1 cannot reach %s" % s))
	nav.unbolted = false
	beam.x = 2.8
	nav.refresh()
	if nav.reachable(rope_a, rope_b): bad("night 1 is open from the start")
	if solve.is_empty() or table.is_empty(): bad("night 1 has no solution")
	print("night 1: way in %s, locked %s, table lit %s" % [span(solve), span(locked), span(table)])

func night2() -> void:
	var beam := Beam.new()
	var nav := Land2.new(beam)
	var ground: Array[Vector2] = [Vector2(6.9, 1.6), Vector2(-13.6, 1.6), Vector2(-0.95, 3.2), Vector2(10.6, 3.2), Vector2(8.3, -0.7), Vector2(9.4, -0.75), Vector2(-11.8, -0.2),
		Vector2(-9.6, -0.6), Vector2(-7.4, -0.7), Vector2(4.25, -0.85), Vector2(2.2, -0.6), Vector2(3.05, -0.8), Vector2(10.0, -0.7)]
	var square := ground[0]
	var terrace := Vector2(-5.1, -3.9)
	var cafe := Vector2(3.4, -4.2)
	var school := Vector2(14.6, -3.75)
	nav.refresh()
	for p in ground:
		if not nav.reachable(square, p): bad("night 2 cannot reach %s" % p)
	for p: Vector2 in [terrace, cafe, school]:
		if nav.reachable(square, p): bad("night 2 %s is open from the start" % p)
	for p: Vector2 in [Vector2(-2.75, -1.6), Vector2(-3.55, -1.5)]:
		if not nav.reachable(terrace, p): bad("night 2 cannot reach %s on the terrace" % p)
	for p: Vector2 in [Vector2(2.6, -2.2), Vector2(3.6, -2.2)]:
		if not nav.reachable(cafe, p): bad("night 2 cannot reach %s in the coffee house" % p)
	if not nav.reachable(school, Vector2(17.1, -3.95)): bad("night 2 cannot reach the blackboard")
	beam.on = 1.0
	# orchard: pot and bed in one light, then a tree to climb, and a way down again with the tin lit
	var plant := []
	var climb := []
	var tin := []
	var tip := []
	var wrong := []
	nav.planted.a = true
	sweep(beam, nav, -14.0, 0.5, func() -> void:
		if nav.reachable(square, terrace): bad("night 2 the wrong bed leads up"))
	nav.planted.b = true
	sweep(beam, nav, -14.0, 0.5, func() -> void:
		var walk_lit := beam.lit(Vector2(-11.8, -0.2)) and beam.lit(Vector2(-7.4, -0.7))
		if beam.lit(Land2.POT) and beam.lit(Land2.BED_B) and walk_lit: plant.append(beam.x)
		if nav.reachable(square, terrace): climb.append(beam.x)
		if nav.tilt() == 1: tip.append(beam.x)
		if nav.tilt() == -1: wrong.append(beam.x)
		if nav.tin_free() and beam.lit(Land2.TIN): bad("night 2 the tin can be read without the pin, light %.1f" % beam.x)
		if beam.lit(Land2.TIN) and nav.reachable(terrace, square): tin.append(beam.x))
	if tip.size() < 8 or wrong.is_empty(): bad("night 2 the scales are too hard to tip")
	print("night 2: the scales free the tin %s, press on it %s" % [span(tip), span(wrong)])
	if plant.is_empty() or climb.is_empty() or tin.is_empty(): bad("night 2 orchard has no solution")
	# coffee house: the slate can be lit and left dark, and the unlocked door works in the light
	var talk := []
	var behind := Vector2(2.75, -4.2)
	var paper := []
	var bare := []
	var enter := []
	nav.unlocked = true
	sweep(beam, nav, -4.5, 9.5, func() -> void:
		if beam.dist(Land2.SLATE) > 1.05: talk.append(beam.x)
		if beam.lit(Land2.KEY_POT) and nav.reachable(square, Vector2(3.6, -2.2)): enter.append(beam.x)
		if nav.reachable(square, behind) and not nav.reachable(behind, square): bad("night 2 shut in behind the counter at %.1f" % beam.x)
		if nav.reachable(square, behind) and beam.lit(Land2.LIST): paper.append(beam.x)
		if beam.lit(Land2.KEY_POT) and nav.reachable(square, behind) and not beam.lit(Land2.LIST): bare.append(beam.x))
	if talk.is_empty() or enter.is_empty() or paper.size() < 8: bad("night 2 coffee house has no solution")
	if bare.is_empty() or paper.size() >= enter.size(): bad("night 2 the counter asks for nothing")
	beam.x = 3.1
	if nav.reachable(square, behind): bad("night 2 the counter is open as soon as the door is")
	print("night 2: the paper behind the counter %s, bare wall %s" % [span(paper), span(bare)])
	# school: three pushes in the light, climb in the dark, read in the light, and out again
	var push := []
	var climb_in := []
	var board := []
	for i in 4:
		nav.cart = i
		sweep(beam, nav, 8.5, 20.0, func() -> void:
			if i < 3 and not nav.reachable(square, Vector2(Land2.CART_X[i] - 1.0, Land2.CART_Z)): bad("night 2 cannot get behind the cart at %d" % i)
			if i < 3 and nav.reachable(square, school): bad("night 2 school open with the cart at %d" % i)
			if i == 0 and beam.lit(nav.cart_at(0), 0.9) and beam.lit(nav.cart_at(3), 0.9): push.append(beam.x)
			if i == 3 and nav.reachable(square, school): climb_in.append(beam.x)
			if i == 3 and beam.all_lit(Land2.BOARD): board.append(beam.x))
	if push.is_empty() or climb_in.is_empty() or board.is_empty(): bad("night 2 school has no solution")
	print("night 2: plant %s, climb %s, tin and way down %s | slate dark %s, coffee house open %s | push %s, climb in %s, board %s" % [span(plant), span(climb), span(tin), span(talk), span(enter), span(push), span(climb_in), span(board)])

func night3() -> void:
	var beam := Beam.new()
	var nav := Land3.new(beam)
	var shore := Vector2(0.2, 0.0)
	var ropes := {chapel = Vector2(4.4, 1.1), boat = Vector2(-4.4, 1.1)}
	var middle := Vector2(10.3, -2.0)
	var top := Vector2(17.5, -0.4)
	var raft := Vector2(-11.6, -1.0)          # its deck once it is under the rock
	var ledge := Vector2(-13.7, -2.3)
	for p: Vector2 in ropes.values():
		if not nav.reachable(shore, p): bad("night 3 cannot reach the rope %s" % p)
	for p: Vector2 in [middle, top, raft, ledge, Vector2(-9.2, -1.2)]:
		if nav.reachable(shore, p): bad("night 3 %s is open from the start" % p)
	for p: Vector2 in [Vector2(20.15, -3.5), Vector2(21.3, -2.8), Vector2(21.7, -0.6)]:
		if not nav.reachable(top, p): bad("night 3 cannot reach %s from the chapel rock" % p)
	for p: Vector2 in [Vector2(-15.2, -0.3), Vector2(-16.6, -0.3)]:
		if not nav.reachable(ledge, p): bad("night 3 cannot reach %s from the boat rock" % p)
	beam.on = 1.0
	var over := []
	var log_ok := []
	var both := []
	sweep(beam, nav, 2.0, 22.0, func() -> void:
		if nav.reachable(shore, middle): over.append(beam.x)
		if nav.reachable(middle, top): log_ok.append(beam.x)
		if nav.reachable(top, middle) != nav.reachable(middle, top): bad("night 3 the log leads only one way at %.1f" % beam.x)
		if nav.reachable(shore, top): both.append(beam.x))
	if over.is_empty() or log_ok.size() < 8: bad("night 3 chapel has no solution")
	if not both.is_empty(): bad("night 3 one can walk to the chapel without turning the light: %s" % span(both))
	# the raft lies short of the rock: from no place of the light does it lead up there, and it can be pushed
	var pushing := []
	for k in Land3.PUSHES:
		nav.raft_x = Land3.RAFT.x + Land3.PUSH * (Land3.PUSHES - k)
		var deck := Vector2(nav.raft_x - 0.35, -1.0)
		var hands := Vector2(nav.raft_x + 1.35, Land3.RAFT.y)
		var found := []
		sweep(beam, nav, -18.5, -2.0, func() -> void:
			if nav.reachable(deck, ledge): bad("night 3 the rock is reached from the raft %d pushes short at %.1f" % [Land3.PUSHES - k, beam.x])
			if nav.reachable(shore, hands) and beam.lit(Vector2(nav.raft_x, -1.2), 1.0) and beam.lit(Vector2(nav.raft_x - Land3.PUSH, -1.2), 0.9): found.append(beam.x))
		if found.is_empty(): bad("night 3 push %d cannot be made" % (k + 1))
		pushing.append(span(found))
	print("night 3: pushes %s" % ", ".join(pushing))
	nav.raft_x = Land3.RAFT.x
	var to_raft := []
	var off := []
	var boat := []
	both = []
	sweep(beam, nav, -18.5, -2.0, func() -> void:
		if nav.reachable(shore, raft): to_raft.append(beam.x)
		if nav.reachable(raft, ledge): off.append(beam.x)
		if beam.lit(Land3.LETTER): boat.append(beam.x)
		if nav.reachable(shore, ledge): both.append(beam.x))
	if to_raft.is_empty() or off.is_empty() or boat.is_empty(): bad("night 3 boat has no solution")
	if not both.is_empty(): bad("night 3 one can walk to the boat without turning the light: %s" % span(both))
	print("night 3: to the middle rock %s, over the log %s of 2..22 (%d places) | to the raft %s, off it %d places, boat lit %s" % [span(over), span(log_ok), log_ok.size(), span(to_raft), off.size(), span(boat)])

func night4_rock() -> void:
	var beam := Beam.new()
	beam.r = Vector2(4.7, 4.8)
	var nav := Land4.new(beam)
	var rope := Vector2(3.6, 1.4)
	var ledge := Vector2(13.5, -2.1)
	var crank := Vector2(17.4, -0.4)
	for p: Vector2 in [Vector2(1.5, -1.8), Vector2(5.3, -1.8), Vector2(0.4, 0.2), Vector2(0.2, -0.9)]:
		if not nav.reachable(rope, p): bad("night 4 cannot reach %s" % p)
	if nav.reachable(rope, ledge) or nav.reachable(rope, crank) or nav.reachable(ledge, crank): bad("night 4 the rock is open from the start")
	if not nav.reachable(Vector2(15.3, 0.6), crank): bad("night 4 the crank cannot be reached on top")
	beam.on = 1.0
	var day := []
	var over := []
	var climb := []
	for i in 4:
		var push := []
		var plant := []
		nav.stop = i
		sweep(beam, nav, 1.0, 17.5, func() -> void:
			var behind := nav.boat_at() - Vector2(1.45, 0)
			if nav.reachable(rope, behind) and nav.rolls(): push.append(beam.x)
			if nav.reachable(rope, behind) and beam.lit(nav.boat_at()) and beam.lit(Vector2(5.3, -1.8)) and beam.lit(Land4.JUG): plant.append(beam.x)
			if nav.reachable(rope, ledge): over.append(beam.x)
			if beam.dist(Land4.SLATE) > 1.05: day.append(beam.x)
			for k in 8:                         # what has not been done yet keeps the rock closed
				nav.sealed = k & 1
				nav.planted = k & 2
				nav.boat_y = Land4.UP if k & 4 and nav.sealed and nav.boat_dark() else Land4.DOWN
				nav.refresh()
				var up := nav.reachable(ledge, crank)
				if up and not (k == 7 and i == 3): bad("night 4 the rock is open with %d at stop %d" % [k, i])
				if up: climb.append(beam.x)
				if up and nav.reachable(rope, crank): bad("night 4 one can walk all the way, light %.1f" % beam.x)
			nav.boat_y = Land4.DOWN)
		if i < 3 and push.is_empty(): bad("night 4 the boat cannot be pushed from stop %d" % i)
		if plant.is_empty(): bad("night 4 nothing can be planted at stop %d" % i)
		print("night 4 rock, stop %d: push %s, plant %s" % [i, span(push), span(plant)])
	if day.is_empty() or over.is_empty() or climb.is_empty(): bad("night 4 the rock has no solution")
	print("night 4 rock: a day goes by %s, to the ledge %s, up the tree %s" % [span(day), span(over), span(climb)])

func night4() -> void:
	var beam := Beam.new()
	beam.r = Vector2(5.5, 5.2)
	beam.x = 4.55
	beam.on = 1.0
	var nav := Land1.new(beam)
	nav.no_lock = true
	nav.refresh()
	if not nav.reachable(Vector2(-1.0, 1.75), Vector2(9.35, -1.9)): bad("night 4 cannot reach the table")
	if not beam.lit(Land1.CHAIR) or not beam.lit(Land1.LETTER): bad("night 4 the table is not lit")
	print("night 4: the table can be reached")
