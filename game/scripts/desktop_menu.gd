extends CanvasLayer
## The settings of the computer version, which has no web page around it: language, sound,
## full screen and the check for a new version. ☰ or Esc opens it and the game waits.

const Updates := preload("updates.gd")
const VOLUME := 60          # until the player moves the slider

const W := {
	"settings": ["Ρυθμίσεις", "Settings"],
	"lang": ["Γλώσσα: Ελληνικά", "Language: English"],
	"volume": ["Ένταση ήχου", "Volume"],
	"full": ["Πλήρης οθόνη (F11)", "Full screen (F11)"],
	"check": ["Έλεγχος για ενημέρωση", "Check for update"],
	"again": ["Ξανά από την αρχή της νύχτας", "Start this night again"],
	"back": ["Συνέχεια", "Continue"],
	"quit": ["Έξοδος", "Quit"],
	"version": ["Έκδοση %s", "Version %s"],
	"checking": ["Ψάχνω…", "Looking…"],
	"latest": ["Έχεις την τελευταία έκδοση.", "You have the latest version."],
	"loading": ["Κατεβαίνει η έκδοση %s… %d%%", "Downloading version %s… %d%%"],
	"ready": ["Η έκδοση %s κατέβηκε. Θα συνεχίσεις από εκεί που είσαι.", "Version %s is downloaded. You will go on from where you are."],
	"restart": ["Επανεκκίνηση τώρα", "Restart now"],
	"offline": ["Δεν μπόρεσα να ελέγξω. Δοκίμασε όταν έχεις internet.", "Could not check. Try again with internet."],
	"failed": ["Η ενημέρωση δεν ολοκληρώθηκε. Μένει η έκδοση που έχεις.", "The update did not finish. You keep the version you have."],
	"exe": ["Η νέα έκδοση χρειάζεται καινούργιο .exe.", "The new version needs a new .exe."],
}

var shade := ColorRect.new()
var rows := VBoxContainer.new()
var open_button := Button.new()
var lang_button: Button
var full_button: Button
var check_button: Button
var restart_button: Button
var back_button: Button
var again_button: Button
var quit_button: Button
var volume_label := Label.new()
var slider := HSlider.new()
var status := Label.new()
var version_label := Label.new()
var http: HTTPRequest
var found := {}               # what version.json said
var state := ""               # key of W shown under the buttons


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("faros_ui")
	open_button.text = "☰"
	open_button.focus_mode = Control.FOCUS_NONE
	open_button.custom_minimum_size = Vector2(56, 56)
	open_button.add_theme_font_size_override("font_size", 28)
	open_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
	open_button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	open_button.pressed.connect(toggle)
	add_child(open_button)
	shade.color = Color(0.012, 0.02, 0.045, 0.94)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.visible = false
	add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.add_child(centre)
	rows.custom_minimum_size.x = 440
	rows.add_theme_constant_override("separation", 10)
	centre.add_child(rows)
	lang_button = _button(func() -> void:
		Save.set_option("lang", "en" if Texts.lang == "el" else "el")
		Texts.lang = str(Save.option("lang", Texts.lang))
		get_tree().call_group("faros_ui", "restyle"))
	rows.add_child(volume_label)
	slider.max_value = 100
	slider.step = 5
	slider.value = float(Save.option("vol", VOLUME))
	slider.value_changed.connect(func(v: float) -> void:
		Save.set_option("vol", int(v))
		_loudness())
	rows.add_child(slider)
	full_button = _button(full_screen)
	check_button = _button(check)
	for b in [full_button, check_button]: b.visible = not OS.has_feature("mobile")
	restart_button = _button(func() -> void:
		OS.set_restart_on_exit(true)
		get_tree().quit())
	for l: Label in [status, version_label]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rows.add_child(l)
	back_button = _button(toggle)
	again_button = _button(func() -> void:
		toggle()
		get_tree().call_group("faros_night", "start_over"))
	quit_button = _button(func() -> void: get_tree().quit())
	_loudness()
	restyle()


func _button(pressed: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size.y = 56
	b.pressed.connect(pressed)
	rows.add_child(b)
	return b


func _loudness() -> void:
	var v := clampf(float(Save.option("vol", VOLUME)) / 100.0, 0.0, 1.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.001)))
	AudioServer.set_bus_mute(0, v <= 0.0)


func toggle() -> void:
	shade.visible = not shade.visible
	open_button.visible = not shade.visible
	get_tree().paused = shade.visible


func full_screen() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if not k.pressed or k.echo:
		return
	if k.keycode == KEY_ESCAPE:
		toggle()
	elif k.keycode == KEY_F11 or (k.keycode == KEY_ENTER and k.alt_pressed):
		full_screen()
	elif k.keycode == KEY_L or k.physical_keycode == KEY_L:
		lang_button.pressed.emit()


func _word(k: String) -> String:
	return W[k][0 if Texts.lang == "el" else 1]


func restyle() -> void:
	lang_button.text = _word("lang")
	volume_label.text = _word("volume")
	full_button.text = _word("full")
	check_button.text = _word("check")
	restart_button.text = _word("restart")
	back_button.text = _word("back")
	quit_button.text = _word("quit")
	again_button.text = _word("again")
	version_label.text = _word("version") % Updates.version()
	restart_button.visible = state == "ready"
	check_button.visible = state != "ready"
	check_button.disabled = state in ["checking", "loading"]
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
		restyle()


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
