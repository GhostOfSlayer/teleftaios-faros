extends CanvasLayer
## The menu of the computer and the phone version, which have no web page around them: settings, progress,
## controls and the check for a new version. ☰, Esc or Start opens it and the game waits.

const Updates := preload("updates.gd")
const VOLUME := 60          # until the player moves the slider

const W := {
	"paused": ["Παύση", "Paused"],
	"settings": ["Ρυθμίσεις", "Settings"],
	"progress": ["Πρόοδος", "Progress"],
	"controls": ["Χειρισμός", "Controls"],
	"lang": ["Γλώσσα: Ελληνικά", "Language: English"],
	"size0": ["Γράμματα: Κανονικά", "Text: Normal"],
	"size1": ["Γράμματα: Μεγάλα", "Text: Large"],
	"size2": ["Γράμματα: Πολύ μεγάλα", "Text: Very large"],
	"vol": ["Ένταση", "Volume"],
	"music": ["Μουσική", "Music"],
	"effects": ["Ήχοι", "Sounds"],
	"captions": ["Λεζάντες ήχων: %s", "Sound captions: %s"],
	"edge": ["Έντονο όριο φωτός: %s", "Strong edge of the light: %s"],
	"buzz": ["Δόνηση: %s", "Vibration: %s"],
	"on": ["Ναι", "On"],
	"off": ["Όχι", "Off"],
	"full": ["Πλήρης οθόνη (F11)", "Full screen (F11)"],
	"check": ["Έλεγχος για ενημέρωση", "Check for update"],
	"again": ["Ξανά από την αρχή της νύχτας", "Start this night again"],
	"again_text": ["Η νύχτα που παίζεις θα ξαναρχίσει. Οι προηγούμενες μένουν όπως είναι.", "The night you are playing will start again. The ones before it stay as they are."],
	"again_yes": ["Ναι, από την αρχή", "Yes, start again"],
	"go": ["Συνέχεια", "Continue"],
	"back": ["Πίσω", "Back"],
	"cancel": ["Άκυρο", "Cancel"],
	"quit": ["Έξοδος", "Quit"],
	"version": ["Έκδοση %s", "Version %s"],
	"saved": ["Αποθηκεύεται μόνη της σε κάθε βήμα. Με τον κωδικό συνεχίζεις σε άλλη συσκευή ή στον browser.", "Saved by itself at every step. With the code you can go on on another device or in the browser."],
	"copy": ["Αντιγραφή κωδικού", "Copy the code"],
	"file": ["Αποθήκευση σε αρχείο", "Save as a file"],
	"paste": ["Επικόλληση κωδικού", "Paste a code"],
	"pick": ["Άνοιγμα αρχείου", "Open a file"],
	"erase": ["Διαγραφή προόδου", "Erase progress"],
	"erase_text": ["Να σβηστεί όλη η πρόοδος; Νύχτες, τέλη και αναμμένα μέρη. Δεν γίνεται αναίρεση.", "Erase all progress? Nights, endings and places you lit. This cannot be undone."],
	"erase_yes": ["Ναι, διάγραψέ τη", "Yes, erase it"],
	"load_text": ["Ο κωδικός είναι σωστός. Η τωρινή πρόοδος θα αντικατασταθεί.", "The code is good. Your present progress will be replaced."],
	"load_yes": ["Φόρτωσέ τον", "Load it"],
	"copied": ["Αντιγράφηκε.", "Copied."],
	"written": ["Αποθηκεύτηκε.", "Saved."],
	"unwritten": ["Δεν αποθηκεύτηκε.", "It was not saved."],
	"bad": ["Αυτό δεν είναι κωδικός του παιχνιδιού.", "That is not a code from this game."],
	"keys": ["Ποντίκι: πάτα για να περπατήσεις ή να αγγίξεις έναν χρυσό κύκλο. Στο σχοινί, σύρε.\n\nΠληκτρολόγιο: WASD περπάτημα, βελάκια ή Tab διάλεξε κύκλο, Enter πήγαινε εκεί. Στο σχοινί, αριστερά και δεξιά στρέφουν το φως, με Shift πιο αργά. H βοήθεια, L γλώσσα, Esc μενού.\n\nΧειριστήριο: μοχλός περπάτημα, σταυρός διάλεξε κύκλο, A πήγαινε εκεί. Στο σχοινί, αριστερά και δεξιά. Y βοήθεια, Start μενού.",
		"Mouse: click to walk or to touch a gold ring. At a rope, drag.\n\nKeyboard: WASD to walk, arrows or Tab to choose a ring, Enter to go there. At a rope, left and right turn the light, slower with Shift. H for help, L for language, Esc for the menu.\n\nGamepad: stick to walk, D-pad to choose a ring, A to go there. At a rope, left and right. Y for help, Start for the menu."],
	"touch": ["Πάτα κάπου για να περπατήσεις εκεί. Οι χρυσοί κύκλοι δείχνουν ό,τι μπορείς να αγγίξεις. Στο σχοινί, σύρε αριστερά ή δεξιά για να στρέψεις το φως. Το «?» δίνει βοήθεια, λίγη λίγη.",
		"Tap somewhere to walk there. Gold rings show what you can touch. At a rope, drag left or right to turn the light. The “?” gives help, a little at a time."],
	"checking": ["Ψάχνω…", "Looking…"],
	"latest": ["Έχεις την τελευταία έκδοση.", "You have the latest version."],
	"loading": ["Κατεβαίνει η έκδοση %s… %d%%", "Downloading version %s… %d%%"],
	"ready": ["Η έκδοση %s κατέβηκε. Θα συνεχίσεις από εκεί που είσαι.", "Version %s is downloaded. You will go on from where you are."],
	"restart": ["Επανεκκίνηση τώρα", "Restart now"],
	"offline": ["Δεν μπόρεσα να ελέγξω. Δοκίμασε όταν έχεις internet.", "Could not check. Try again with internet."],
	"failed": ["Η ενημέρωση δεν ολοκληρώθηκε. Μένει η έκδοση που έχεις.", "The update did not finish. You keep the version you have."],
	"exe": ["Η νέα έκδοση χρειάζεται καινούργιο .exe.", "The new version needs a new .exe."],
}
const SIZES: Array[float] = [1.0, 1.18, 1.36]      # the same as in the browser
const FILE := "faros-proodos.txt"

var shade := ColorRect.new()
var rows := VBoxContainer.new()
var open_button := Button.new()
var page := "main"
var said := ""                # key of W: what the last button did
var code := {}                # progress waiting for a yes
var status: Label
var http: HTTPRequest
var found := {}               # what version.json said
var state := ""               # key of W: how the update is going


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("faros_ui")
	get_tree().quit_on_go_back = false
	open_button.text = "☰"
	Ui.style_button(open_button, 28)
	open_button.custom_minimum_size = Vector2(76, 76)
	open_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 20)
	open_button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	open_button.modulate.a = 0.75
	open_button.pressed.connect(toggle)
	add_child(open_button)
	shade.color = Color(0.012, 0.02, 0.045, 0.97)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.visible = false
	add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.add_child(centre)
	rows.custom_minimum_size.x = 600
	rows.add_theme_constant_override("separation", 10)
	centre.add_child(rows)
	_loudness()


# ---- pages

func show_page(p: String, on := 0) -> void:
	page = p
	for c in rows.get_children():
		rows.remove_child(c)
		c.queue_free()
	status = null
	call("_page_" + p)
	var buttons := rows.find_children("*", "Control", true, false).filter(func(c: Control) -> bool: return c.focus_mode == Control.FOCUS_ALL)
	if shade.visible and buttons.size(): buttons[clampi(on, 0, buttons.size() - 1)].grab_focus()

func _page_main() -> void:
	_title("paused")
	_button("go", toggle)
	_button("settings", show_page.bind("settings"))
	_button("progress", show_page.bind("progress"))
	_button("controls", show_page.bind("controls"))
	_button("again", show_page.bind("again"))
	if not OS.has_feature("mobile"):
		if state == "ready": _button("restart", func() -> void:
			OS.set_restart_on_exit(true)
			get_tree().quit())
		else: _button("check", check).disabled = state in ["checking", "loading"]
	_button("quit", func() -> void: get_tree().quit())
	status = _text("", 22)
	_update_status()
	_text(_word("version") % Updates.version(), 20)

func _page_settings() -> void:
	_title("settings")
	_button("lang", func() -> void:
		Save.set_option("lang", "en" if Texts.lang == "el" else "el")
		Texts.lang = str(Save.option("lang", Texts.lang))
		get_tree().call_group("faros_ui", "restyle"))
	var k := maxi(0, SIZES.find(Shell.size))
	_button("size%d" % k, _change.bind("size", SIZES[(k + 1) % 3]))
	_slider("vol", VOLUME)
	_slider("music", 100)
	_slider("effects", 100)
	_switch("captions", Shell.captions)
	_switch("edge", Shell.strong)
	if OS.has_feature("mobile"): _switch("buzz", Shell.buzzing)
	else: _button("full", full_screen)
	_button("back", show_page.bind("main", 1))

func _page_progress() -> void:
	_title("progress")
	_text(_word("saved"), 23)
	_button("copy", func() -> void:
		DisplayServer.clipboard_set(Save.code())
		_say("copied"))
	var files := DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE)
	if files: _button("file", func() -> void:
		DisplayServer.file_dialog_show(_word("file"), OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS), FILE, false, DisplayServer.FILE_DIALOG_MODE_SAVE_FILE, PackedStringArray(["*.txt"]), _write_file))
	_button("paste", func() -> void: _take_code(DisplayServer.clipboard_get()))
	if files: _button("pick", func() -> void:
		DisplayServer.file_dialog_show(_word("pick"), OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS), "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, PackedStringArray(["*.txt"]), _read_file))
	_button("erase", show_page.bind("erase"))
	_button("back", show_page.bind("main", 2))
	if said != "": _text(_word(said), 23)

func _page_controls() -> void:
	_title("controls")
	_text(_word("touch" if OS.has_feature("mobile") else "keys"), 24).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_button("back", show_page.bind("main", 3))

func _page_again() -> void:
	_sure("again", "again_text", "again_yes", "main", func() -> void:
		toggle()
		get_tree().call_group("faros_night", "start_over"))

func _page_erase() -> void:
	_sure("erase", "erase_text", "erase_yes", "progress", _become.bind({}))

func _page_load() -> void:
	_sure("progress", "load_text", "load_yes", "progress", func() -> void: _become(code))

func _sure(title: String, text: String, yes: String, back: String, then: Callable) -> void:
	_title(title)
	_text(_word(text), 25)
	_button("cancel", show_page.bind(back))
	_button(yes, then)

# ---- progress

func _say(k: String) -> void:
	said = k
	show_page("progress")
	said = ""

func _write_file(ok: bool, paths: PackedStringArray, _filter: int) -> void:
	if not ok or paths.is_empty(): return
	var f := FileAccess.open(paths[0], FileAccess.WRITE)
	if f != null: f.store_string(Save.code())
	_say("written" if f != null else "unwritten")

func _read_file(ok: bool, paths: PackedStringArray, _filter: int) -> void:
	if not ok or paths.is_empty(): return
	var f := FileAccess.open(paths[0], FileAccess.READ)
	_take_code(f.get_buffer(mini(f.get_length(), 13000)).get_string_from_utf8() if f != null else "")

func _take_code(text: String) -> void:
	var s: Variant = Save.read_code(text)
	if s == null: return _say("bad")
	code = s
	show_page("load")

func _become(s: Dictionary) -> void:
	get_tree().call_group("faros_night", "leave")
	Save.become(s)
	get_tree().paused = false
	get_tree().reload_current_scene()

# ---- pieces

func _title(k: String) -> void:
	_text(_word(k), 38).add_theme_color_override("font_color", Ui.GOLD)

func _text(t: String, px: int) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = 600
	l.add_theme_font_size_override("font_size", roundi(px * (1.0 + (Shell.size - 1.0) * 0.5)))
	l.add_theme_color_override("font_color", Ui.PALE)
	rows.add_child(l)
	return l

func _button(k: String, pressed: Callable, text := "") -> Button:
	var b := Button.new()
	b.text = text if text != "" else _word(k)
	Ui.style_button(b, roundi(25 * (1.0 + (Shell.size - 1.0) * 0.5)))
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size.y = 58
	b.pressed.connect(pressed)
	rows.add_child(b)
	return b

func _switch(k: String, on: bool) -> void:
	_button(k, _change.bind(k, not on), _word(k) % _word("on" if on else "off"))

func _slider(k: String, otherwise: int) -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 18)
	rows.add_child(line)
	var l := _text(_word(k), 25)
	l.reparent(line)
	l.custom_minimum_size.x = 170
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var s := HSlider.new()
	s.max_value = 100
	s.step = 5
	s.value = float(Save.option(k, otherwise))
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.custom_minimum_size.y = 50
	var ring := StyleBoxFlat.new()             # so one can see that it is this one the keys move
	ring.bg_color = Color(0.03, 0.06, 0.12, 0.9)
	ring.set_corner_radius_all(20)
	ring.set_border_width_all(4)
	ring.border_color = Color(1.0, 0.92, 0.72)
	s.focus_entered.connect(func() -> void: l.add_theme_color_override("font_color", Ui.GOLD))
	s.focus_exited.connect(func() -> void: l.add_theme_color_override("font_color", Ui.PALE))
	s.add_theme_stylebox_override("focus", ring)
	s.value_changed.connect(func(v: float) -> void:
		Save.set_option(k, int(v))
		Shell.apply(get_tree())
		_loudness())
	line.add_child(s)

func _change(k: String, v: Variant) -> void:
	Save.set_option(k, v)
	Shell.apply(get_tree())


func _loudness() -> void:
	var v := clampf(float(Save.option("vol", VOLUME)) / 100.0, 0.0, 1.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.001)))
	AudioServer.set_bus_mute(0, v <= 0.0)


func toggle() -> void:
	shade.visible = not shade.visible
	open_button.visible = not shade.visible
	get_tree().paused = shade.visible
	get_tree().call_group("faros_choices", "hold", shade.visible)
	if shade.visible: show_page("main")

func _back() -> void:
	if not shade.visible: toggle()
	elif page == "main": toggle()
	else: show_page("progress" if page in ["erase", "load"] else "main")


func full_screen() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST: _back()                # the back button of Android
	elif what == NOTIFICATION_APPLICATION_PAUSED and not shade.visible: toggle()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_START: toggle()
		elif event.button_index == JOY_BUTTON_B and shade.visible: _back()
		else: return
		get_viewport().set_input_as_handled()
		return
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if k.keycode == KEY_ESCAPE:
		_back()
	elif k.keycode == KEY_F11 or (k.keycode == KEY_ENTER and k.alt_pressed):
		full_screen()
		get_viewport().set_input_as_handled()
	elif k.keycode == KEY_L or k.physical_keycode == KEY_L:
		Save.set_option("lang", "en" if Texts.lang == "el" else "el")
		Texts.lang = str(Save.option("lang", Texts.lang))
		get_tree().call_group("faros_ui", "restyle")


func _word(k: String) -> String:
	return W[k][0 if Texts.lang == "el" else 1]


## The page again, after a word or a setting changed. The same button stays chosen.
func restyle() -> void:
	if not shade.visible: return
	var here := get_viewport().gui_get_focus_owner()
	var all := rows.find_children("*", "Control", true, false).filter(func(c: Control) -> bool: return c.focus_mode == Control.FOCUS_ALL)
	if here is HSlider: return                # it is being moved
	show_page(page, maxi(0, all.find(here)))


func _update_status() -> void:
	if status == null: return
	status.visible = state != ""
	if state == "loading":
		var done := 0.0 if http == null else float(http.get_downloaded_bytes()) / maxf(found.size, 1.0)
		status.text = _word("loading") % [found.version, clampi(int(done * 100.0), 0, 99)]
	elif state == "ready":
		status.text = _word("ready") % found.version
	elif state != "":
		status.text = _word(state)


func _process(_dt: float) -> void:
	if state == "loading":
		_update_status()


func _set_state(s: String) -> void:
	state = s
	restyle()


func _request(url: String, to: String, done: Callable) -> void:
	if http != null:
		http.queue_free()
	http = HTTPRequest.new()
	http.download_file = to
	http.timeout = 20.0 if to == "" else 0.0
	http.use_threads = true           # so the speed does not depend on the frames drawn
	http.download_chunk_size = 1 << 20
	add_child(http)
	http.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
		done.call(result == HTTPRequest.RESULT_SUCCESS and code == 200, body))
	if http.request(url) != OK:
		done.call(false, PackedByteArray())


func check() -> void:
	_set_state("checking")
	# the number at the end keeps a cache on the way from answering with an old file
	_request(Updates.PAGE + "version.json?t=%d" % Time.get_unix_time_from_system(), "", _answered)


func _answered(ok: bool, body: PackedByteArray) -> void:
	var d: Variant = JSON.parse_string(body.get_string_from_utf8()) if ok else null
	if not d is Dictionary or not d.has_all(["version", "engine", "min_exe", "size", "sha256"]):
		return _set_state("offline")
	found = d
	# what is running, or what already waits for the next start
	var have := Updates.version()
	var waiting: Variant = Updates.read().get("current")
	if waiting is Dictionary and Updates.newer(str(waiting.version), have):
		have = str(waiting.version)
	if not Updates.newer(str(d.version), have):
		if have != Updates.version():
			found = waiting
			return _set_state("ready")
		return _set_state("latest")
	var exe := str(Engine.get_meta("faros_exe", Updates.version()))
	if d.engine != Updates.engine() or Updates.newer(str(d.min_exe), exe):
		return _set_state("exe")
	DirAccess.make_dir_recursive_absolute(Updates.DIR)
	_request(Updates.PAGE + "faros.pck?v=" + str(d.version), Updates.DIR + "download.part", _downloaded)
	_set_state("loading")


## Only a download that is whole, byte for byte, is taken into use.
func _downloaded(ok: bool, _body: PackedByteArray) -> void:
	var part := Updates.DIR + "download.part"
	var file := "faros-%s.pck" % str(found.version).validate_filename()
	if ok and FileAccess.get_sha256(part) == found.sha256 \
			and DirAccess.rename_absolute(part, Updates.DIR + file) == OK:
		Updates.adopt({version = found.version, engine = found.engine, sha256 = found.sha256, file = file})
		_set_state("ready")
	else:
		DirAccess.remove_absolute(part)
		_set_state("failed")
