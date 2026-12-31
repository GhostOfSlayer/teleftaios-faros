class_name Save
extends RefCounted
## What the game remembers between nights and visits.

const PATH := "user://faros.cfg"
const KEY := "faros.save"      # in the browser, where the menu can export, import and erase it
const JARS := {orchard = "markos", cafe = "stratis", school = "anthi"}   # place of the second night, whose oil it burns
const PLACES := 6                                                         # the house, three in the village, two in the cove

static var unlocked := 1             # last night one may start
static var night := 1                # the one being played
static var lit: Array[String] = []   # places that were given light in this story
static var ever: Array[String] = []  # places ever seen in any story
static var endings: Array[String] = []
static var crank := false            # the last night: the lighthouse can turn everywhere again
static var fresh_crank := false      # it was found just now
static var mid := {}                 # the night half played: see Night.snapshot
static var quick := false            # came straight from the night before, so no title
static var keep := true              # tests play without touching the file
static var loaded := false


static func start() -> void:
	if loaded:
		return
	loaded = true
	var c := ConfigFile.new()
	var web: Variant = Shell.read(KEY) if keep else null
	if web is Dictionary:
		unlocked = clampi(int(web.get("unlocked", 1)), 1, 4)
		lit.assign(web.get("lit", []).filter(func(p: Variant) -> bool: return p is String))
		ever.assign(web.get("ever", []).filter(func(p: Variant) -> bool: return p is String))
		endings.assign(web.get("endings", []).filter(func(p: Variant) -> bool: return p is String))
		crank = bool(web.get("crank", false))
		_take_mid(web.get("mid"))
	elif keep and _load(c):
		unlocked = clampi(int(c.get_value("faros", "unlocked", 1)), 1, 4)
		lit.assign(c.get_value("faros", "lit", []))
		ever.assign(c.get_value("faros", "ever", []))
		endings.assign(c.get_value("faros", "endings", []))
		crank = c.get_value("faros", "crank", false)
		_take_mid(c.get_value("faros", "mid", {}))
		Texts.lang = str(c.get_value("faros", "lang", Shell.device_lang()))
		if Shell.web():          # a save from before 1.1 moves to the browser's own storage
			if Shell.read("faros.settings") == null:
				Shell.write("faros.settings", {lang = Texts.lang})
			store()
	elif not Shell.web():
		Texts.lang = Shell.device_lang()
	night = int(mid.night) if not mid.is_empty() else unlocked

## Only a night that could really have been left half way is taken back.
static func _take_mid(m: Variant) -> void:
	mid = {}
	if not m is Dictionary or not (m.get("night") is float or m.get("night") is int) or not m.get("lit") is Array:
		return
	var n := int(m.night)
	if n < 1 or n > unlocked or n == 4 and bool(m.get("rock", false)) == crank:
		return
	mid = m

static func store() -> void:
	if not keep:
		return
	if Shell.web():
		Shell.write(KEY, {unlocked = unlocked, lit = lit, ever = ever, endings = endings, crank = crank, mid = mid})
		return
	var c := ConfigFile.new()
	_load(c)                     # keeps the settings that are in the same file
	c.set_value("faros", "unlocked", unlocked)
	c.set_value("faros", "lit", lit)
	c.set_value("faros", "ever", ever)
	c.set_value("faros", "endings", endings)
	c.set_value("faros", "crank", crank)
	c.set_value("faros", "mid", mid)
	c.set_value("faros", "lang", Texts.lang)
	_put(c)

## A setting of the computer version, kept without touching what the night has done so far.
static func set_option(key: String, value: Variant) -> void:
	if not keep:
		return
	var c := ConfigFile.new()
	_load(c)
	c.set_value("faros", key, value)
	_put(c)

static func option(key: String, otherwise: Variant) -> Variant:
	var c := ConfigFile.new()
	_load(c)
	return c.get_value("faros", key, otherwise)

## The file, or the copy made before its last change if it was cut short.
static func _load(c: ConfigFile) -> bool:
	if FileAccess.file_exists(PATH) and c.load(PATH) == OK and c.has_section("faros"):
		return true
	c.clear()
	return FileAccess.file_exists(PATH + ".bak") and c.load(PATH + ".bak") == OK

## Written beside and then moved into place, so a stop half way loses nothing.
static func _put(c: ConfigFile) -> void:
	var old := ConfigFile.new()
	if FileAccess.file_exists(PATH) and old.load(PATH) == OK and old.has_section("faros"):
		DirAccess.copy_absolute(PATH, PATH + ".bak")
	if c.save(PATH + ".tmp") == OK:
		DirAccess.rename_absolute(PATH + ".tmp", PATH)

static func store_mid(m: Dictionary) -> void:
	mid = m
	store()

static func light(place: String) -> void:
	if not lit.has(place):
		lit.append(place)

static func remember(place: String) -> void:
	if not ever.has(place):
		ever.append(place)

static func finished(n: int) -> void:
	unlocked = maxi(unlocked, mini(n + 1, 4))
	mid = {}
	store()

## Starting a night again undoes what was burned on it and after it.
static func rewind(n: int) -> void:
	var later := {1: ["home", "orchard", "cafe", "school", "chapel", "boat"], 2: ["orchard", "cafe", "school", "chapel", "boat"], 3: ["chapel", "boat"], 4: []}
	for p: String in later[n]:
		lit.erase(p)
	if n < 4: crank = false
	# a night chosen from the title may have no story before it
	if n > 1: light("home")
	if n > 2:
		for p: String in ["orchard", "cafe"]:
			if lit.filter(func(q: String) -> bool: return JARS.has(q)).size() < 2:
				light(p)

## The jar that the second night left unburned.
static func left_jar() -> String:
	for p: String in JARS:
		if not lit.has(p):
			return JARS[p]
	return "anthi"

static func dark_place() -> String:
	for p: String in JARS:
		if not lit.has(p):
			return p
	return "school"

# ---- the code that carries progress to another device: the same as in web_src/menu.js

static func code() -> String:
	return Marshalls.utf8_to_base64(JSON.stringify({game = "faros", save = {unlocked = unlocked, lit = lit, ever = ever, endings = endings, crank = crank, mid = mid}}))

## Null if it is not a code of this game.
static func read_code(text: String) -> Variant:
	text = text.strip_edges()
	if text.length() < 20 or text.length() > 12000 or not RegEx.create_from_string("^[A-Za-z0-9+/=]+$").search(text): return null
	var d: Variant = JSON.parse_string(Marshalls.base64_to_raw(text).get_string_from_utf8())
	if not d is Dictionary or d.get("game") != "faros" or not d.get("save") is Dictionary: return null
	var s: Dictionary = d.save
	if not s.get("unlocked") is float or s.unlocked != floorf(s.unlocked) or s.unlocked < 1 or s.unlocked > 4: return null
	for k: String in ["lit", "ever", "endings"]:
		var a: Variant = s.get(k)
		if not a is Array or a.size() >= 50 or not a.all(func(x: Variant) -> bool: return x is String and x.length() < 30): return null
	return s

## All progress becomes what such a code says; without one, as on the first day.
static func become(s: Dictionary) -> void:
	unlocked = int(s.get("unlocked", 1))
	lit.assign(s.get("lit", []))
	ever.assign(s.get("ever", []))
	endings.assign(s.get("endings", []))
	crank = bool(s.get("crank", false))
	_take_mid(s.get("mid"))
	night = int(mid.night) if not mid.is_empty() else unlocked
	quick = false
	store()
