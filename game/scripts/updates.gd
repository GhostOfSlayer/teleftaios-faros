extends RefCounted
## The downloaded versions of the computer game, kept beside the progress (never in it).
## state.json names the one in use, the one before it, and how often the one in use was
## started without reaching the game. Two such starts and the one before comes back.

const PAGE := "https://ghostofslayer.github.io/teleftaios-faros/windows/"
const DIR := "user://update/"
const STATE := DIR + "state.json"


## The version inside the game files as they are now.
static func version() -> String:
	return FileAccess.get_file_as_string("res://version.txt").strip_edges()


static func engine() -> String:
	var v := Engine.get_version_info()
	return "%d.%d" % [v.major, v.minor]


static func newer(a: String, b: String) -> bool:
	var x := a.split(".")
	var y := b.split(".")
	for i in maxi(x.size(), y.size()):
		var p := int(x[i]) if i < x.size() else 0
		var q := int(y[i]) if i < y.size() else 0
		if p != q:
			return p > q
	return false


static func read() -> Dictionary:
	var d: Variant = null
	if FileAccess.file_exists(STATE):
		d = JSON.parse_string(FileAccess.get_file_as_string(STATE))
	return d if d is Dictionary else {}


static func write(d: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var f := FileAccess.open(STATE + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(d))
	f.close()
	DirAccess.rename_absolute(STATE + ".tmp", STATE)


static func _good(e: Variant, base: String) -> bool:
	return e is Dictionary and e.get("engine") == engine() and newer(str(e.get("version", "")), base) \
		and FileAccess.file_exists(DIR + str(e.get("file", ""))) \
		and FileAccess.get_sha256(DIR + str(e.get("file", ""))) == e.get("sha256")


## The pack to lay over the .exe at this start, or "". Called once, before the game opens.
static func pick() -> String:
	var s := read()
	if s.is_empty():
		return ""
	var base := version()
	if int(s.get("tries", 0)) >= 2 or not _good(s.get("current"), base):
		s = {current = s.get("previous"), previous = null, tries = 0}
		if not _good(s.current, base):
			s.current = null
	if s.current != null:
		s.tries = int(s.get("tries", 0)) + 1
	write(s)
	_tidy(s)
	return "" if s.current == null else DIR + str(s.current.file)


## The game is up and running: whatever was started is good.
static func confirm() -> void:
	var s := read()
	if int(s.get("tries", 0)) > 0:
		s.tries = 0
		write(s)


## Takes a finished, checked download into use from the next start.
static func adopt(entry: Dictionary) -> void:
	var s := read()
	write({current = entry, previous = s.get("current"), tries = 0})


static func _tidy(s: Dictionary) -> void:
	var keep := ["state.json"]
	for k: String in ["current", "previous"]:
		if s.get(k) is Dictionary:
			keep.append(str(s[k].get("file", "")))
	for f: String in DirAccess.get_files_at(DIR):
		if not keep.has(f):
			DirAccess.remove_absolute(DIR + f)
