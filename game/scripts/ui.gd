class_name Ui
extends CanvasLayer
## Titles, thoughts, oil drops, the rope dial, the letter and the end card.

signal night_chosen(n: int)

const GOLD := Color(1.0, 0.80, 0.48)
const PALE := Color(0.90, 0.92, 0.98)
const INK := Color(0.16, 0.11, 0.08)

const HELP_AT := Vector2(268, 62)
var lamp_at := Vector2.INF           # where the burning lamp is on the screen: the oil and the ? keep off it
var corner := Vector2.ZERO           # how far they have moved
var lost := Vector2.INF              # where he is on the screen when something hides him: his lantern shines through
var lost_a := 0.0
const DIAL_WIDE := 92.0              # how much of the bottom the dial takes on a wide screen

static func wide(s: Vector2) -> bool:
	return s.x > s.y * 1.25

## What a tap on the dial means: -1 or 1 on one of its halves, 0 when it is not on the dial at all.
func on_dial(p: Vector2, s: Vector2) -> int:
	if dial < 0.5: return 0
	var half := s.x / 2.0
	var on := Rect2(half - 284.0, s.y - 72.0, 568.0, 72.0).has_point(p) if wide(s) else p.distance_to(Vector2(half, s.y + 502.0)) < 704.0
	return 0 if not on else 1 if p.x > half else -1

class Canvas extends Control:
	var ui: Ui
	func _draw() -> void:
		ui.paint(self)

var canvas := Canvas.new()
var title := Label.new()
var sub := Label.new()
var tap := Label.new()
var thought := Label.new()
var letter := Panel.new()
var letter_text := Label.new()
var letter_close := Label.new()
var end_side := false              # on a wide screen the card keeps to the left half
var end_box := VBoxContainer.new()
var end1 := Label.new()
var end2 := Label.new()
var again := Button.new()
var next := Button.new()
var nights := HBoxContainer.new()
var fresh := Button.new()            # a night left half way can also be started again
var tap_key := "tap"
var ask_box := PanelContainer.new()
var ask_text := Label.new()
var ask_yes := Button.new()
var ask_no := Button.new()
var ask_key := ""
var here := Button.new()             # last night: "light it here"
var letter_key := "letter"
var slate := false                   # chalk on a board instead of ink on paper
var end_keys: Array[String] = ["end1", "end2"]
var next_key := "next2"
var again_key := "again"
var night_key := "night1"
var paper := StyleBoxFlat.new()
var veil := ColorRect.new()

var marks: Array[Dictionary] = []    # {at: Vector2, a: float}
var drops := 5
var drops_a := 0.0
var oil_plate := StyleBoxFlat.new()
var dial := 0.0                      # 0 hidden, 1 shown
var dial_x := 0.0
var hand := 0.0                      # "drag here" hint
var thought_key := ""
var thought_left := 0.0
var thought_high := false            # on a wide screen, while the light is turned, words stand above the scene
var keys := false                    # the player uses a keyboard or a gamepad
var heard: Array[Dictionary] = []    # captions: {text, left}
var help_button := Button.new()     # ask for one step of help
var help_on := false
var help_step := 0                   # steps given, and how many there are
var help_of := 3
var help_call := 0.0                 # it glows when the player seems stuck
var fades := {}
var lines := VBoxContainer.new()
var time := 0.0


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	veil.color = Color(0.012, 0.02, 0.045)
	for c: Control in [veil, canvas]:
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(c)
	canvas.ui = self
	_label(root, title, 74, Color(1.0, 0.90, 0.72), 0.13)
	_label(root, sub, 30, PALE, 0.20)
	_label(root, tap, 32, PALE, 0.73)
	_label(root, thought, 31, PALE, 0.74)
	thought.modulate.a = 0.0
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0.015, 0.03, 0.065, 0.66)
	plate.set_corner_radius_all(26)
	plate.set_content_margin_all(14)
	thought.add_theme_stylebox_override("normal", plate)
	thought.remove_theme_color_override("font_shadow_color")

	paper.set_corner_radius_all(5)
	oil_plate.bg_color = Color(0.03, 0.05, 0.09, 0.5)
	oil_plate.set_corner_radius_all(26)
	paper.shadow_color = Color(0, 0, 0, 0.55)
	paper.shadow_size = 26
	letter.add_theme_stylebox_override("panel", paper)
	letter.set_anchors_preset(Control.PRESET_CENTER)
	letter.offset_left = -315
	letter.offset_right = 315
	letter.offset_top = -330
	letter.offset_bottom = 330
	letter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	letter.rotation = -0.012
	letter.pivot_offset = Vector2(315, 330)
	root.add_child(letter)
	letter_text.set_anchors_preset(Control.PRESET_FULL_RECT)
	letter_text.offset_left = 46
	letter_text.offset_right = -46
	letter_text.offset_top = 40
	letter_text.offset_bottom = -98
	letter_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	letter_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	letter_text.add_theme_font_size_override("font_size", 30)
	letter_text.add_theme_color_override("font_color", INK)
	letter_text.add_theme_constant_override("line_spacing", 5)
	letter.add_child(letter_text)
	letter_close.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	letter_close.offset_top = -84
	letter_close.offset_bottom = -20
	letter_close.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	letter_close.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letter.add_child(letter_close)
	letter.modulate.a = 0.0

	end_box.set_anchors_preset(Control.PRESET_TOP_WIDE)
	end_box.anchor_top = 0.09
	end_box.offset_left = 40
	end_box.offset_right = -40
	end_box.add_theme_constant_override("separation", 16)
	end_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(end_box)
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.add_theme_stylebox_override("panel", plate)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	end_box.add_child(card)
	lines.custom_minimum_size.x = 600
	lines.add_theme_constant_override("separation", 10)
	card.add_child(lines)
	for l: Label in [end1, end2]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_color_override("font_color", Color(1.0, 0.95, 0.86))
		lines.add_child(l)
	end1.add_theme_font_size_override("font_size", 54)
	end2.add_theme_font_size_override("font_size", 30)
	for b: Button in [next, again]:
		style_button(b, 30)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.custom_minimum_size = Vector2(360, 84)
		end_box.add_child(b)
	end_box.modulate.a = 0.0
	end_box.visible = false

	nights.set_anchors_preset(Control.PRESET_CENTER_TOP)
	nights.anchor_top = 0.77
	nights.grow_horizontal = Control.GROW_DIRECTION_BOTH
	nights.add_theme_constant_override("separation", 14)
	root.add_child(nights)
	style_button(fresh, 26)
	fresh.anchor_left = 0.5
	fresh.anchor_right = 0.5
	fresh.grow_horizontal = Control.GROW_DIRECTION_BOTH
	fresh.custom_minimum_size = Vector2(330, 76)
	fresh.visible = false
	root.add_child(fresh)

	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.015, 0.03, 0.065, 0.88)
	box.set_corner_radius_all(26)
	box.set_content_margin_all(24)
	ask_box.add_theme_stylebox_override("panel", box)
	ask_box.anchor_left = 0.5
	ask_box.anchor_right = 0.5
	ask_box.anchor_top = 0.94
	ask_box.anchor_bottom = 0.94
	ask_box.offset_left = -330
	ask_box.offset_right = 330
	ask_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	ask_box.visible = false
	root.add_child(ask_box)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 20)
	ask_box.add_child(rows)
	ask_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ask_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ask_text.add_theme_font_size_override("font_size", 31)
	ask_text.add_theme_color_override("font_color", PALE)
	rows.add_child(ask_text)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 20)
	rows.add_child(cols)
	for b: Button in [ask_no, ask_yes]:
		style_button(b, 29)
		b.custom_minimum_size = Vector2(0, 84)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cols.add_child(b)

	style_button(here, 31)
	here.anchor_left = 0.5
	here.anchor_right = 0.5
	here.anchor_top = 0.13
	here.anchor_bottom = 0.13
	here.offset_left = -165
	here.offset_right = 165
	here.offset_bottom = 88
	here.modulate.a = 0.0
	here.visible = false
	root.add_child(here)

	style_button(help_button, 34)
	help_button.text = "?"
	help_button.position = HELP_AT - Vector2(38, 38)
	help_button.custom_minimum_size = Vector2(76, 76)
	help_button.modulate.a = 0.0
	help_button.visible = false
	root.add_child(help_button)

	root.move_child(canvas, -1)
	add_to_group("faros_ui")
	add_to_group("faros_choices")
	restyle()

## The words again, after the language or their size was changed in the menu.
func restyle() -> void:
	var k := Shell.size
	for p: Array in [[sub, 30], [tap, 32], [thought, 31], [ask_text, 31], [end2, 30], [ask_no, 29], [ask_yes, 29], [again, 30], [next, 30]]:
		p[0].add_theme_font_size_override("font_size", roundi(p[1] * k))
	for b: Button in [next, again]:
		b.custom_minimum_size = Vector2(360.0 * k + 40.0, 84)
	_paper()
	retext()

func _label(root: Control, l: Label, size: int, col: Color, y: float) -> void:
	l.anchor_right = 1.0
	l.anchor_top = y
	l.anchor_bottom = y
	l.offset_left = 24
	l.offset_right = -24
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0.01, 0.02, 0.05, 0.7))
	l.add_theme_constant_override("shadow_outline_size", 9)
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(l)

static func style_button(b: Button, size: int) -> void:
	for s: String in ["normal", "hover", "pressed", "focus"]:
		var f := StyleBoxFlat.new()
		f.bg_color = Color(0.03, 0.06, 0.12, 0.62 if s != "pressed" else 0.9)
		f.set_corner_radius_all(44)
		f.set_border_width_all(2)
		f.border_color = Color(GOLD, 0.75 if s == "hover" else 0.4)
		if s == "focus":                  # drawn over the others
			f.draw_center = false
			f.border_color = Color(1.0, 0.92, 0.72)
			f.set_border_width_all(5)
		b.add_theme_stylebox_override(s, f)
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", GOLD)
	b.add_theme_color_override("font_hover_color", GOLD)
	b.focus_mode = Control.FOCUS_NONE

func retext() -> void:
	title.text = Texts.t("title")
	sub.text = Texts.t(night_key)
	tap.text = Texts.t(tap_key)
	fresh.text = Texts.t("again")
	letter_text.text = Texts.t(letter_key)
	letter_close.text = Texts.t(("close_board" if letter_key == "letter_anthi" else "close_chalk") if slate else "close")
	end1.text = Texts.t(end_keys[0])
	end2.text = "\n".join(end_keys.slice(1).map(Texts.t))
	again.text = Texts.t(again_key)
	next.text = Texts.t(next_key)
	next.visible = next_key != ""
	ask_text.text = Texts.t(ask_key)
	ask_yes.text = Texts.t("yes")
	ask_no.text = Texts.t("no")
	here.text = Texts.t("here")
	for i in nights.get_child_count():
		nights.get_child(i).text = _numeral(i)
	if thought_key != "":
		thought.text = Texts.t(thought_key)
	_fit_letter()
	canvas.queue_redraw()

func say(key: String, secs := 5.5) -> void:
	if not Texts.T.has(key):
		return
	if keys and Texts.T.has(key + "_keys"): key += "_keys"
	thought_key = key
	thought.text = Texts.t(key)
	thought_left = secs
	Shell.note("said " + key)

## A letter on paper, or words in chalk.
func open_letter(key: String, on_slate := false) -> void:
	letter_key = key
	slate = on_slate
	_paper()
	retext()
	fade(letter, 1.0, 0.7)

func _paper() -> void:
	paper.bg_color = Color(0.075, 0.115, 0.105) if slate else Color(0.93, 0.87, 0.73)
	paper.border_color = Color(0.34, 0.21, 0.12)
	paper.set_border_width_all(16 if slate else 0)
	letter_text.add_theme_color_override("font_color", Color(0.88, 0.90, 0.85) if slate else INK)
	letter_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if slate and letter_key != "letter_anthi" else HORIZONTAL_ALIGNMENT_LEFT
	# a strip of its own, so it reads as something to press and not as part of the letter
	var ink := Color(0.96, 0.96, 0.90) if slate else INK
	var strip := StyleBoxFlat.new()
	strip.bg_color = Color(ink, 0.12)
	strip.border_color = Color(ink, 0.55)
	strip.set_border_width_all(2)
	strip.set_corner_radius_all(32)
	letter_close.add_theme_stylebox_override("normal", strip)
	letter_close.add_theme_color_override("font_color", ink)

func ask(key: String) -> void:
	ask_key = key
	retext()
	hush()
	ask_box.visible = true
	ask_box.modulate.a = 0.0
	fade(ask_box, 1.0, 0.35)

## Larger words get a taller sheet; if a long letter still does not fit, its words shrink to it.
func _fit_letter() -> void:
	if not is_inside_tree() or letter_text.text == "":
		return
	var tall := minf(660.0 * Shell.size, maxf(660.0, get_viewport().get_visible_rect().size.y - 120.0))
	letter.offset_top = -tall / 2
	letter.offset_bottom = tall / 2
	letter.pivot_offset = Vector2(315, tall / 2)
	var font := letter_text.get_theme_font("font")
	var px := roundi((38 if slate and letter_key != "letter_anthi" else 30) * Shell.size)
	while px > 22:
		var h := font.get_multiline_string_size(letter_text.text, HORIZONTAL_ALIGNMENT_LEFT, 538.0, px).y
		var lines_n := h / font.get_height(px)
		if h + lines_n * 5.0 <= tall - 144.0:
			break
		px -= 1
	letter_text.add_theme_font_size_override("font_size", px)
	# as large as the strip can hold
	var close := roundi(30 * Shell.size)
	var room := minf(letter.offset_right - letter.offset_left, 630.0) - 120.0
	close = mini(close, floori(close * room / maxf(font.get_string_size(letter_close.text, HORIZONTAL_ALIGNMENT_LEFT, -1, close).x, 1.0)))
	letter_close.add_theme_font_size_override("font_size", close)
	var half := font.get_string_size(letter_close.text, HORIZONTAL_ALIGNMENT_LEFT, -1, close).x / 2.0 + 34.0
	letter_close.offset_left = 315.0 - half
	letter_close.offset_right = half - 315.0

## An upright screen has room under the name and at the bottom; a wide one is short, so things sit apart.
func _place_title() -> void:
	var s := sub.get_viewport_rect().size
	var upright := s.y > s.x
	# the name stays on one line: a longer one is drawn smaller
	var wide := title.get_theme_font("font").get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 74).x
	title.add_theme_font_size_override("font_size", mini(74, floori(74.0 * (s.x - 60.0) / maxf(wide, 1.0))))
	for p: Array in [[sub, 0.20 if upright else 0.27], [tap, 0.73 if upright else 0.65]]:
		p[0].anchor_top = p[1]
		p[0].anchor_bottom = p[1]
	nights.anchor_top = 0.77 if upright else 0.76
	fresh.anchor_top = nights.anchor_top + (110.0 if nights.get_child_count() else 0.0) / s.y
	fresh.anchor_bottom = fresh.anchor_top

## Round buttons for the nights one may start.
func offer_nights(count: int, current: int, half_way := false) -> void:
	if half_way:
		tap_key = "tap_on"
		fresh.visible = true
	if count < 2:
		return
	for i in count:
		var b := Button.new()
		b.text = _numeral(i)
		style_button(b, 30)
		b.custom_minimum_size = Vector2(88, 88)
		for look: String in ["normal", "hover"]:      # solid, because the tower may stand right behind
			var f: StyleBoxFlat = b.get_theme_stylebox(look)
			f.bg_color = Color(0.03, 0.06, 0.12, 0.94)
			if i + 1 == current: f.border_color = GOLD
		if i + 1 != current: b.add_theme_color_override("font_color", Color(GOLD, 0.65))
		b.pressed.connect(func() -> void: night_chosen.emit(i + 1))
		nights.add_child(b)

func _numeral(i: int) -> String:
	return (["Α΄", "Β΄", "Γ΄", "Δ΄"] if Texts.lang == "el" else ["I", "II", "III", "IV"])[i]

## A sound in words, small, at the upper left.
func caption(key: String, secs := 3.6) -> void:
	if not Texts.T.has(key): return
	for h in heard:
		if h.key == key:
			h.left = secs
			return
	heard.append({key = key, left = secs, a = 0.0})
	if heard.size() > 3: heard.pop_front()

func _choices() -> Array:
	return [ask_no, ask_yes, next, again, fresh] + nights.get_children()

func use_keys(on: bool) -> void:
	if keys == on: return
	keys = on
	hold(false)

## While the menu is open nothing under it can be chosen.
func hold(on: bool) -> void:
	for b: Button in _choices(): b.focus_mode = Control.FOCUS_ALL if keys and not on else Control.FOCUS_NONE

func focus_title() -> void:
	if get_viewport().gui_get_focus_owner() != null: return
	if nights.visible and nights.get_child_count(): nights.get_child(0).grab_focus()
	elif fresh.visible: fresh.grab_focus()

func _keep_focus() -> void:
	if not keys or get_viewport().gui_get_focus_owner() != null: return
	if ask_box.visible and ask_box.modulate.a > 0.3: ask_no.grab_focus()
	elif end_box.visible: (next if next.visible else again).grab_focus()

func hush() -> void:
	thought_left = 0.0

func fade(c: CanvasItem, a: float, secs := 0.8) -> Tween:
	if fades.has(c) and fades[c].is_valid():
		fades[c].kill()
	var tw := create_tween()
	tw.tween_property(c, "modulate:a", a, secs)
	fades[c] = tw
	return tw

func _process(dt: float) -> void:
	time += dt
	thought_left -= dt
	var screen := get_viewport().get_visible_rect().size
	var aside := end_side and screen.x > screen.y
	end_box.anchor_right = 0.46 if aside else 1.0
	# words sit above the dial when the dial is up, and grow upwards; a wide screen has no room there without
	# covering what the light falls on, so they go to the top, and stay there until they have been read
	var high := wide(screen) and (dial > 0.0 or thought_high and thought_left > 0.0)
	if high != thought_high and thought.modulate.a < 0.02: thought_high = high
	thought.modulate.a = move_toward(thought.modulate.a, 1.0 if thought_left > 0.0 and high == thought_high else 0.0, dt * (2.2 if high == thought_high else 6.0))
	var y := 0.0 if thought_high else lerpf(0.90, 0.745, dial)
	thought.anchor_top = y
	thought.anchor_bottom = y
	var line := thought.get_theme_font("font").get_string_size(thought.text, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(31 * Shell.size)).x + 60.0
	var side := maxf(330.0 if thought_high else 24.0, (canvas.size.x - line) / 2.0)
	thought.offset_left = side
	thought.offset_right = -side
	if thought_high and corner.x > 1.0:            # the oil stands on the right: the words end before it
		thought.offset_left = clampf(lamp_at.x + 80.0 if lamp_at.is_finite() else 330.0, 200.0, 330.0)
		thought.offset_right = -575.0
	thought.offset_top = 22.0 if thought_high else -thought.get_minimum_size().y
	thought.offset_bottom = 22.0 + thought.get_minimum_size().y if thought_high else 0.0
	# "light it here" leaves room for two lines of words above it, so that it does not move under the finger
	var two := 2.0 * thought.get_theme_font("font").get_height(roundi(31 * Shell.size)) + 28.0
	here.offset_top = maxf(0.0, 36.0 + maxf(two, thought.get_minimum_size().y) - here.anchor_top * canvas.size.y) if high else here.offset_top if here.visible else 0.0
	here.offset_bottom = here.offset_top + 88.0
	lines.custom_minimum_size.x = 440.0 if aside else clampf(canvas.size.x - 120.0, 560.0, 860.0)
	help_button.modulate.a = move_toward(help_button.modulate.a, 0.62 + 0.38 * help_call if help_on and not ask_box.visible and letter.modulate.a < 0.1 else 0.0, dt * 1.5)
	help_button.visible = help_button.modulate.a > 0.05
	_keep_off_the_lamp(dt)
	lost_a = move_toward(lost_a, 1.0 if lost.is_finite() else 0.0, dt * 2.5)
	_keep_focus()
	for h in heard:
		h.left -= dt
		h.a = move_toward(h.a, 1.0 if h.left > 0.0 else 0.0, dt * 3.0)
	heard = heard.filter(func(h: Dictionary) -> bool: return h.left > 0.0 or h.a > 0.0)
	tap.self_modulate.a = 0.85 + 0.15 * sin(time * 2.2)
	_place_title()
	canvas.queue_redraw()

func paint(c: Control) -> void:
	var s := c.size
	if lost_a > 0.01 and lost.is_finite():
		for i in 7: c.draw_circle(lost, 34.0 - 4.0 * i, Color(0.04, 0.07, 0.14, lost_a * 0.11), true, -1, true)
		c.draw_circle(lost, 7.0, Color(1.0, 0.90, 0.66, lost_a * 0.95), true, -1, true)
	for m in marks:
		var a: float = m.a
		if a < 0.01:
			continue
		var p: Vector2 = m.at
		var home: Vector2 = m.get("home", p)
		var off := home.distance_to(p)
		if off > 26.0:                     # it gave way to another: a thread shows what it belongs to
			c.draw_line(p.move_toward(home, 20.0), home, Color(GOLD, 0.45 * a), 1.5, true)
			c.draw_circle(home, 3.5, Color(GOLD, 0.8 * a), true, -1, true)
		if m.get("on", false):             # the one that Enter goes to
			c.draw_arc(p, 31.0, 0, TAU, 48, Color(1.0, 0.95, 0.82, 0.95), 4.0, true)
			for i in 4:
				var out := Vector2.from_angle(TAU * i / 4.0 + PI / 4.0)
				c.draw_line(p + out * 34.0, p + out * (44.0 + 3.0 * sin(time * 3.0)), Color(1.0, 0.95, 0.82, 0.95), 4.0, true)
			a = 1.0
		var k := fmod(time * 0.7, 1.0)
		c.draw_circle(p, 9.0, Color(GOLD, 0.95 * a), true, -1, true)
		c.draw_arc(p, 19.0, 0, TAU, 40, Color(GOLD, 0.75 * a), 2.5, true)
		c.draw_arc(p, 19.0 + 20.0 * k, 0, TAU, 40, Color(GOLD, 0.55 * a * (1.0 - k)), 2.0, true)
	if drops_a > 0.01:
		oil_plate.bg_color.a = 0.5 * drops_a         # it must be read over the beam too
		c.draw_style_box(oil_plate, Rect2(corner + Vector2(13, 15), Vector2(208, 86)))
		c.draw_string(c.get_theme_default_font(), corner + Vector2(26, 46), Texts.t("names"), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(PALE, 0.8 * drops_a))
		for i in 5:
			_drop(c, corner + Vector2(40 + i * 38, 76), i < drops, drops_a)
	if letter.modulate.a < 0.3:
		var font := c.get_theme_default_font()
		var px := roundi(25 * Shell.size)
		var y := 128.0 + corner.y
		for h in heard:
			var words := Texts.t(h.key)
			var room := minf(s.x - 52.0, 640.0)
			var size := font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, room, px)
			c.draw_rect(Rect2(18, y - 4, size.x + 18, size.y + 8), Color(0.012, 0.02, 0.05, 0.72 * h.a))
			c.draw_multiline_string(font, Vector2(27, y + font.get_ascent(px)), words, HORIZONTAL_ALIGNMENT_LEFT, room, px, -1, Color(PALE, h.a))
			y += size.y + 14.0
	if help_button.visible:
		var ha := help_button.modulate.a
		if help_call > 0.01:
			var hk := fmod(time * 0.5, 1.0)
			c.draw_arc(corner + HELP_AT, 38.0 + 16.0 * hk, 0, TAU, 48, Color(GOLD, 0.7 * help_call * (1.0 - hk)), 2.5, true)
		for i in help_of:                  # one light for every step already given
			c.draw_circle(corner + HELP_AT + Vector2((i - (help_of - 1) / 2.0) * 15.0, 52.0), 4.0, Color(GOLD, ha if i < help_step else 0.28 * ha), true, -1, true)
	if dial > 0.01:
		_dial(c, s)

func _drop(c: Control, p: Vector2, full: bool, a: float) -> void:
	var pts := PackedVector2Array()
	for i in 25:
		var t := TAU * i / 24.0
		var r := 11.0
		var q := Vector2(sin(t) * r, -cos(t) * r)
		if q.y < 0:
			q = Vector2(q.x * (1.0 - 0.62 * pow(-q.y / r, 1.4)), q.y * 1.7)
		pts.append(p + q)
	if full:
		c.draw_colored_polygon(pts.slice(0, 24), Color(1.0, 0.70, 0.24, a))
	c.draw_polyline(pts, Color(GOLD if full else PALE, (0.9 if full else 0.4) * a), 1.8, true)

func _keep_off_the_lamp(dt: float) -> void:
	var s := get_viewport().get_visible_rect().size
	var places := [Vector2.ZERO, Vector2(s.x - 560.0, 0.0), Vector2(0.0, maxf(lamp_at.y + 105.0, 0.0) if lamp_at.is_finite() else 0.0)]
	var to: Vector2 = places[0]
	for p: Vector2 in places:
		var r := Rect2(p + Vector2(10, 10), Vector2(310, 120))
		if not lamp_at.is_finite() or lamp_at.distance_to(lamp_at.clamp(r.position, r.end)) > (70.0 if p.distance_to(corner) < 2.0 else 85.0):
			to = p
			break
	corner = corner.lerp(to, 1.0 - exp(-7.0 * dt)) if corner.distance_to(to) > 1.0 else to
	help_button.position = corner + HELP_AT - Vector2(38, 38)

func _dial(c: Control, s: Vector2) -> void:
	if wide(s):
		_dial_wide(c, s)
		return
	# the top of a big brass wheel that turns with the light
	var r := 620.0
	var mid := Vector2(s.x / 2, s.y - 118 + r + (1.0 - dial) * 160)
	var half := minf(0.5, (s.x / 2 - 30) / r)
	c.draw_arc(mid, r + 34, -PI / 2 - half, -PI / 2 + half, 60, Color(0.02, 0.04, 0.09, 0.72 * dial), 92, true)
	c.draw_arc(mid, r + 78, -PI / 2 - half, -PI / 2 + half, 60, Color(GOLD, 0.75 * dial), 3, true)
	var step := 0.045
	var off := fposmod(dial_x * 0.09, step)
	var a := -half
	var k := ceili((-half - off) / step)
	while k * step + off < half:
		a = k * step + off
		var edge := 1.0 - pow(absf(a) / half, 3.0)
		var major := posmod(k - floori(dial_x * 0.09 / step), 5) == 0
		var d := Vector2(sin(a), -cos(a))
		c.draw_line(mid + d * (r + (40 if major else 54)), mid + d * (r + 74), Color(GOLD, (0.95 if major else 0.5) * dial * edge), 3.0 if major else 2.0, true)
		k += 1
	for sgn: float in [-1.0, 1.0]:
		var p := Vector2(s.x / 2 + sgn * (62 + 5 * sin(time * 2.4)), s.y - 128 + (1.0 - dial) * 160)
		c.draw_polyline(PackedVector2Array([p + Vector2(-9 * sgn, -13), p + Vector2(7 * sgn, 0), p + Vector2(-9 * sgn, 13)]), Color(GOLD, dial), 4, true)
	if hand > 0.01:
		var q := Vector2(s.x / 2 + 120 * sin(time * 1.9), s.y - 60)
		c.draw_circle(q, 22, Color(1, 0.95, 0.85, 0.35 * hand), true, -1, true)
		c.draw_arc(q, 22, 0, TAU, 30, Color(1, 0.95, 0.85, 0.9 * hand), 2.5, true)

## A wide screen is short: only the rim of the wheel, flat along the bottom.
func _dial_wide(c: Control, s: Vector2) -> void:
	var half := 250.0
	var y := s.y - 62.0 + (1.0 - dial) * 90.0
	var x := s.x / 2.0
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0.02, 0.04, 0.09, 0.72 * dial)
	plate.set_corner_radius_all(24)
	c.draw_style_box(plate, Rect2(x - half - 26.0, y, 2.0 * half + 52.0, 48.0))
	c.draw_line(Vector2(x - half, y + 6.0), Vector2(x + half, y + 6.0), Color(GOLD, 0.6 * dial), 2.0, true)
	var step := 26.0
	var off := fposmod(dial_x * 52.0, step)
	for k in range(-11, 11):
		var at := k * step + off
		if absf(at) > half: continue
		var major := posmod(k - floori(dial_x * 52.0 / step), 5) == 0
		var edge := 1.0 - pow(absf(at) / half, 3.0)
		if absf(at) > 40.0: c.draw_line(Vector2(x + at, y + 7.0), Vector2(x + at, y + (34.0 if major else 22.0)), Color(GOLD, (0.95 if major else 0.5) * dial * edge), 3.0 if major else 2.0, true)
	for sgn: float in [-1.0, 1.0]:
		var p := Vector2(x + sgn * (20.0 + 4.0 * sin(time * 2.4)), y + 25.0)
		c.draw_polyline(PackedVector2Array([p + Vector2(-7 * sgn, -10), p + Vector2(5 * sgn, 0), p + Vector2(-7 * sgn, 10)]), Color(GOLD, dial), 3.5, true)
	if hand > 0.01:
		var q := Vector2(x + 120 * sin(time * 1.9), y + 26.0)
		c.draw_circle(q, 16, Color(1, 0.95, 0.85, 0.35 * hand), true, -1, true)
		c.draw_arc(q, 16, 0, TAU, 30, Color(1, 0.95, 0.85, 0.9 * hand), 2.0, true)
