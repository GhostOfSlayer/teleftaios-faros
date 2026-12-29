extends CanvasLayer
## The computer version cannot update itself. It asks GitHub for the newest release
## and, if that is newer, shows one button that opens the download.

const REPO := "https://github.com/GhostOfSlayer/teleftaios-faros"
const DOWNLOAD := REPO + "/releases/latest/download/TeleftaiosFaros-windows.zip"
const LATEST := "https://api.github.com/repos/GhostOfSlayer/teleftaios-faros/releases/latest"

static var found := ""        # the newer version, kept when the scene opens again
static var asked := false
static var closed := false

var box: HBoxContainer
var get_it: Button


func _ready() -> void:
	layer = 20
	add_to_group("faros_ui")
	var mine := str(ProjectSettings.get_setting("application/config/version", ""))
	if mine == "":            # only a released build knows which one it is
		return
	if found != "":
		_offer()
	elif not asked:
		asked = true
		var http := HTTPRequest.new()
		http.timeout = 10.0
		add_child(http)
		http.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
			if result != HTTPRequest.RESULT_SUCCESS or code != 200:
				return
			var d: Variant = JSON.parse_string(body.get_string_from_utf8())
			if d is Dictionary and newer(str(d.get("tag_name", "")).trim_prefix("v"), mine):
				found = str(d.tag_name).trim_prefix("v")
				_offer())
		http.request(LATEST, ["User-Agent: TeleftaiosFaros", "Accept: application/vnd.github+json"])


static func newer(a: String, b: String) -> bool:
	var x := a.split(".")
	var y := b.split(".")
	for i in maxi(x.size(), y.size()):
		var p := int(x[i]) if i < x.size() else 0
		var q := int(y[i]) if i < y.size() else 0
		if p != q:
			return p > q
	return false


func _offer() -> void:
	if closed:
		return
	box = HBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
	box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	get_it = _button(func() -> void: OS.shell_open(DOWNLOAD))
	_button(func() -> void:
		closed = true
		box.queue_free()).text = "×"
	add_child(box)
	restyle()


func _button(pressed: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 22)
	b.custom_minimum_size = Vector2(48, 48)
	b.pressed.connect(pressed)
	box.add_child(b)
	return b


func restyle() -> void:
	if is_instance_valid(get_it):
		get_it.text = ("Νέα έκδοση %s: κατέβασμα" if Texts.lang == "el" else "New version %s: download") % found
