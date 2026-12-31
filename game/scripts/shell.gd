class_name Shell
extends RefCounted
## The bridge to the web page around the game: its menu, settings, comments and counting.
## Outside a browser the settings come from the game's own menu and the rest does nothing.

static var size := 1.0                # how large the words are
static var buzzing := true
static var captions := false         # important sounds are also written
static var strong := false           # the edge of the light is a thick plain line
static var music := 1.0
static var effects := 1.0
static var _calls: Array = []         # JavaScript keeps no hold of these, so we must

static func web() -> bool:
	return OS.has_feature("web")

## The first language is the one of the device, if the game speaks it.
static func device_lang() -> String:
	return "el" if OS.get_locale_language() == "el" else "en"

static func read(key: String) -> Variant:
	if not web():
		return null
	var s: Variant = JavaScriptBridge.eval("(()=>{try{return localStorage.getItem('%s')}catch(e){return null}})()" % key, true)
	return JSON.parse_string(s) if s is String else null

static func write(key: String, value: Variant) -> void:
	if web():
		JavaScriptBridge.eval("try{localStorage.setItem('%s',%s)}catch(e){}" % [key, JSON.stringify(JSON.stringify(value))], true)

static func start(tree: SceneTree) -> void:
	apply(tree)
	if not web() or not _calls.is_empty():
		return
	var changed := JavaScriptBridge.create_callback(func(_a: Array) -> void: apply(tree))
	var pause := JavaScriptBridge.create_callback(func(a: Array) -> void:
		tree.paused = bool(a[0])
		AudioServer.set_bus_mute(0, bool(a[0]) or _volume() <= 0.0))
	var again := JavaScriptBridge.create_callback(func(_a: Array) -> void: tree.call_group("faros_night", "start_over"))
	_calls = [changed, pause, again]
	var w := JavaScriptBridge.get_interface("window")
	var bridge: JavaScriptObject = JavaScriptBridge.create_object("Object")
	bridge.apply = changed
	bridge.pause = pause
	bridge.again = again
	w.farosGame = bridge
	JavaScriptBridge.eval("window.farosShell&&farosShell.ready()", true)

static func _volume() -> float:
	var s: Variant = read("faros.settings")
	return clampf(float(s.get("vol", 100)) / 100.0, 0.0, 1.0) if s is Dictionary else 1.0

static func apply(tree: SceneTree) -> void:
	if not web():
		size = clampf(float(Save.option("size", 1.0)), 1.0, 1.4)
		_common(func(k: String, d: Variant) -> Variant: return Save.option(k, d))
		tree.call_group("faros_ui", "restyle")
		return
	var s: Variant = read("faros.settings")
	if not s is Dictionary:
		return
	_common(func(k: String, d: Variant) -> Variant: return s.get(k, d))
	if s.get("lang") in ["el", "en"]:
		Texts.lang = s.lang
	size = clampf(float(s.get("size", 1.0)), 1.0, 1.4)
	buzzing = bool(s.get("buzz", true))
	var v := _volume()
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.001)))
	AudioServer.set_bus_mute(0, v <= 0.0 or tree.paused)
	tree.call_group("faros_ui", "restyle")

static func _common(get_: Callable) -> void:
	captions = bool(get_.call("captions", false))
	strong = bool(get_.call("edge", false))
	music = clampf(float(get_.call("music", 100)) / 100.0, 0.0, 1.0)
	effects = clampf(float(get_.call("effects", 100)) / 100.0, 0.0, 1.0)
	buzzing = bool(get_.call("buzz", true))

## One of the last things that happened, to go with a comment.
static func note(what: String) -> void:
	if web():
		JavaScriptBridge.eval("window.farosShell&&farosShell.note(%s)" % JSON.stringify(what), true)

## Something to count, with no name attached.
static func count(what: String) -> void:
	if web() and Save.keep:
		JavaScriptBridge.eval("window.farosShell&&farosShell.count(%s)" % JSON.stringify(what), true)

static func buzz(ms: int) -> void:
	if web() and buzzing:
		JavaScriptBridge.eval("navigator.vibrate&&navigator.vibrate(%d)" % ms, true)
	elif OS.has_feature("mobile") and buzzing:
		Input.vibrate_handheld(ms)
