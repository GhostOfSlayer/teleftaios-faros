class_name Shell
extends RefCounted
## The bridge to the web page around the game: its menu, settings, comments and counting.
## Outside a browser every call does nothing.

static var size := 1.0                # how large the words are
static var buzzing := true
static var captions := false         # important sounds are also written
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
	_apply(tree)
	if not web() or not _calls.is_empty():
		return
	var apply := JavaScriptBridge.create_callback(func(_a: Array) -> void: _apply(tree))
	var pause := JavaScriptBridge.create_callback(func(a: Array) -> void:
		tree.paused = bool(a[0])
		AudioServer.set_bus_mute(0, bool(a[0]) or _volume() <= 0.0))
	var again := JavaScriptBridge.create_callback(func(_a: Array) -> void: tree.call_group("faros_night", "start_over"))
	_calls = [apply, pause, again]
	var w := JavaScriptBridge.get_interface("window")
	var bridge: JavaScriptObject = JavaScriptBridge.create_object("Object")
	bridge.apply = apply
	bridge.pause = pause
	bridge.again = again
	w.farosGame = bridge
	JavaScriptBridge.eval("window.farosShell&&farosShell.ready()", true)

static func _volume() -> float:
	var s: Variant = read("faros.settings")
	return clampf(float(s.get("vol", 100)) / 100.0, 0.0, 1.0) if s is Dictionary else 1.0

static func _apply(tree: SceneTree) -> void:
	var s: Variant = read("faros.settings")
	if not s is Dictionary:
		return
	if s.get("lang") in ["el", "en"]:
		Texts.lang = s.lang
	size = clampf(float(s.get("size", 1.0)), 1.0, 1.4)
	buzzing = bool(s.get("buzz", true))
	var v := _volume()
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.001)))
	AudioServer.set_bus_mute(0, v <= 0.0 or tree.paused)
	tree.call_group("faros_ui", "restyle")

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
