class_name SaveStore
extends RefCounted
## A10 run 5 (CHANGE-BRIEF.md §7, Revision 6): the save file. The only code that reads or writes the save
## data or the save file. Main owns one instance (Main.use_save_file()) and reports each finished run
## through record_run(); the run-6 Settings screen will call set_master_volume(). Everyone else only reads
## the getters. A test session gets no store unless the test injects a path.
##
## File (version 1, every key required, no other key allowed):
##   {"version": 1,
##    "records": {"level_1": {"cleared": bool, "best_gate_hp": 0..100}, "level_2": {...},
##                "encounter_1": {...}, "encounter_2": {...}},
##    "endless": {"best_time": finite >= 0},
##    "settings": {"master_volume": 0..1}}
## A slot is cleared exactly when its best gate HP is above 0 (a won run always ends with gate HP > 0),
## so cleared: false with a best above 0, or cleared: true with a best of 0, is corrupt (Revision 6.3).
##
## Load order: missing -> defaults; unreadable -> warn, defaults, no saving (Revision 6.6); not JSON or not
## an object -> corrupt; then "version" is read before any other field: not a whole number -> corrupt,
## above 1 -> newer (warn, defaults, no saving for the session, never written), below 1 -> corrupt; then every field is checked into a
## fresh Dictionary, and only if all pass does it replace the live data (one assignment).
## Corrupt -> warn, defaults, the file is renamed save.json.bad (replacing an older .bad, Revision 6.4); if
## that rename fails saving is disabled (Revision 6.5).
## Write: save.json.tmp first, then renamed over save.json. A failed write warns once and keeps the values
## in memory; later saves try again.

enum LoadStatus { NOT_LOADED, MISSING, OK, CORRUPT, NEWER, UNREADABLE }

const DEFAULT_PATH := "user://save.json"
const VERSION := 1
## Slots for the levels exist now although Level 1 and Level 2 do not; they are validated like the others.
const SLOTS: Array[String] = ["level_1", "level_2", "encounter_1", "encounter_2"]
const ENDLESS_SLOT := "endless"
const WARN_CORRUPT := "The save file was damaged and has been kept as save.json.bad. Starting fresh."
const WARN_CORRUPT_KEPT := "The save file was damaged and could not be set aside. Starting fresh; this session will not save."
const WARN_NEWER := "The save file is from a newer version of Mimic Keep. Starting fresh; this session will not save."
const WARN_UNREADABLE := "The save file could not be read. Starting fresh; this session will not save."
const WARN_UNWRITABLE := "Your progress could not be saved. It is kept until you close the game."

var _path: String
var _data: Dictionary
var _status: LoadStatus = LoadStatus.NOT_LOADED
var _saving_enabled := true
var _warnings: Array[String] = []
var _warned_unwritable := false
var _last_write_ok := true
var _write_count := 0
var _rename_fallbacks := 0


func _init(path: String = DEFAULT_PATH) -> void:
	_path = ProjectSettings.globalize_path(path)
	_data = defaults()


static func defaults() -> Dictionary:
	var records := {}
	for s in SLOTS:
		records[s] = {"cleared": false, "best_gate_hp": 0.0}
	return {"version": VERSION, "records": records, "endless": {"best_time": 0.0},
		"settings": {"master_volume": 1.0}}


# ---- read-only getters -------------------------------------------------------------------------------

func path() -> String:
	return _path

func tmp_path() -> String:
	return _path + ".tmp"

func bad_path() -> String:
	return _path + ".bad"

func last_load_status() -> LoadStatus:
	return _status

func saving_enabled() -> bool:
	return _saving_enabled

func cleared(slot: String) -> bool:
	return bool(_data["records"][slot]["cleared"])

func best_gate_hp(slot: String) -> float:
	return float(_data["records"][slot]["best_gate_hp"])

func endless_best_time() -> float:
	return float(_data["endless"]["best_time"])

func master_volume() -> float:
	return float(_data["settings"]["master_volume"])

## Every warning shown so far, in order; at most one per case (corrupt / newer / unreadable, unwritable).
func warnings() -> Array[String]:
	return _warnings.duplicate()

func warning_count() -> int:
	return _warnings.size()

func warning_text() -> String:
	return _warnings[-1] if not _warnings.is_empty() else ""

func last_write_ok() -> bool:
	return _last_write_ok

## Successful writes of save.json this session.
func write_count() -> int:
	return _write_count

## How often the rename over an existing save.json failed and remove-then-rename was used (expected 0).
func rename_fallbacks() -> int:
	return _rename_fallbacks


# ---- load --------------------------------------------------------------------------------------------

func load_file() -> LoadStatus:
	_data = defaults()
	if not FileAccess.file_exists(_path):
		_status = LoadStatus.MISSING
		return _status
	var f := FileAccess.open(_path, FileAccess.READ)
	if f == null:
		return _refuse(LoadStatus.UNREADABLE, WARN_UNREADABLE)
	var text := f.get_as_text()
	f.close()
	var json := JSON.new()
	if json.parse(text) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return _corrupt()
	var root: Dictionary = json.data
	# The version first, before any other field is looked at.
	if not root.has("version") or not _is_number(root["version"]) or not is_finite(float(root["version"])):
		return _corrupt()
	var v := float(root["version"])
	if v != floorf(v):                   # versions are whole numbers: 1.5 is corrupt, not newer
		return _corrupt()
	if v > VERSION:
		return _refuse(LoadStatus.NEWER, WARN_NEWER)
	if v != VERSION:
		return _corrupt()
	var parsed := _validate_v1(root)
	if parsed.is_empty():
		return _corrupt()
	_data = parsed                       # the only change to live state, after every field passed
	_status = LoadStatus.OK
	return _status


## A fresh, fully checked copy of a version-1 file, or {} if any field is wrong.
func _validate_v1(root: Dictionary) -> Dictionary:
	if not _keys_are(root, ["version", "records", "endless", "settings"]):
		return {}
	var records = root["records"]
	if typeof(records) != TYPE_DICTIONARY or not _keys_are(records, SLOTS):
		return {}
	var out := defaults()
	for s in SLOTS:
		var r = records[s]
		if typeof(r) != TYPE_DICTIONARY or not _keys_are(r, ["cleared", "best_gate_hp"]):
			return {}
		if typeof(r["cleared"]) != TYPE_BOOL or not _in_range(r["best_gate_hp"], 0.0, Tuning.GATE_HP):
			return {}
		var best := float(r["best_gate_hp"])
		if bool(r["cleared"]) != (best > 0.0):
			return {}
		out["records"][s] = {"cleared": bool(r["cleared"]), "best_gate_hp": best}
	var e = root["endless"]
	if typeof(e) != TYPE_DICTIONARY or not _keys_are(e, ["best_time"]) or not _in_range(e["best_time"], 0.0, INF):
		return {}
	out["endless"]["best_time"] = float(e["best_time"])
	var st = root["settings"]
	if typeof(st) != TYPE_DICTIONARY or not _keys_are(st, ["master_volume"]) or not _in_range(st["master_volume"], 0.0, 1.0):
		return {}
	out["settings"]["master_volume"] = float(st["master_volume"])
	return out


static func _is_number(x: Variant) -> bool:
	return typeof(x) == TYPE_INT or typeof(x) == TYPE_FLOAT


## A finite number in [lo, hi] (hi may be INF: then only finite and >= lo).
static func _in_range(x: Variant, lo: float, hi: float) -> bool:
	if not _is_number(x):
		return false
	var f := float(x)
	return is_finite(f) and f >= lo and f <= hi


## Exactly these keys, no more, no fewer.
static func _keys_are(d: Dictionary, keys: Array) -> bool:
	if d.size() != keys.size():
		return false
	for k in keys:
		if not d.has(k):
			return false
	return true


func _corrupt() -> LoadStatus:
	_data = defaults()
	_status = LoadStatus.CORRUPT
	var bad := bad_path()
	if FileAccess.file_exists(bad):
		DirAccess.remove_absolute(bad)               # only the latest bad file is kept (Revision 6.4)
	if DirAccess.rename_absolute(_path, bad) == OK and not FileAccess.file_exists(_path):
		_warn(WARN_CORRUPT)
	else:
		_saving_enabled = false                      # never overwrite a file that was not read (Revision 6.5)
		_warn(WARN_CORRUPT_KEPT)
	return _status


func _refuse(status: LoadStatus, text: String) -> LoadStatus:
	_data = defaults()
	_status = status
	_saving_enabled = false
	_warn(text)
	return _status


func _warn(text: String) -> void:
	_warnings.append(text)
	push_warning("Save: %s (%s)" % [text, _path])


# ---- records and settings ----------------------------------------------------------------------------

## Reports a finished run. slot is one of SLOTS, ENDLESS_SLOT, or "" (never recorded). A slot gets a new
## record only on a win that clears it for the first time or leaves more gate HP than its best; Endless
## only when the time survived is longer than the best. Returns true when a new record was made (it is
## kept in memory even if the write fails).
func record_run(slot: String, won: bool, gate_hp: float, elapsed: float) -> bool:
	if slot == ENDLESS_SLOT:
		if won or not is_finite(elapsed) or elapsed <= endless_best_time():
			return false
		_data["endless"]["best_time"] = elapsed
	elif slot in SLOTS:
		if not won or not is_finite(gate_hp) or gate_hp <= 0.0:
			return false
		if cleared(slot) and gate_hp <= best_gate_hp(slot):
			return false
		_data["records"][slot] = {"cleared": true, "best_gate_hp": clampf(gate_hp, 0.0, Tuning.GATE_HP)}
	else:
		return false
	_write()
	return true


## Saves the master volume (0..1) when it changes; returns true when it changed.
func set_master_volume(v: float) -> bool:
	if not is_finite(v):
		return false
	v = clampf(v, 0.0, 1.0)
	if v == master_volume():
		return false
	_data["settings"]["master_volume"] = v
	_write()
	return true


# ---- write -------------------------------------------------------------------------------------------

func _write() -> bool:
	if not _saving_enabled:               # newer, unreadable, or a corrupt file that could not be set aside
		return false
	_last_write_ok = _write_tmp_then_rename()
	if _last_write_ok:
		_write_count += 1
		_adopt_written()
	elif not _warned_unwritable:
		_warned_unwritable = true
		_warn(WARN_UNWRITABLE)
	return _last_write_ok


## Revision 8: after a successful write, the live values become what the written save.json reads back.
## The file holds the exact full-precision decimal of each value, but Godot 4.7.2's JSON parser reads
## some such texts back as the neighbouring double (1.7166666666666655 -> 1.71666666666666570), so
## without this, memory and the next session could differ by one double step. Same parse and the same
## whole-file check as load_file(); if the file cannot be read back or fails the check (not expected),
## memory is left as it was.
func _adopt_written() -> void:
	var f := FileAccess.open(_path, FileAccess.READ)
	if f == null:
		return
	var text := f.get_as_text()
	f.close()
	var json := JSON.new()
	if json.parse(text) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return
	var parsed := _validate_v1(json.data)
	if not parsed.is_empty():
		_data = parsed


func _write_tmp_then_rename() -> bool:
	var tmp := tmp_path()
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(_data, "\t", false, true))
	var err := f.get_error()
	f.close()
	if err != OK:
		_remove_tmp()
		return false
	if DirAccess.rename_absolute(tmp, _path) == OK:
		return true
	# The rename did not replace an existing save.json: remove it, then rename (Revision 6.7: a crash
	# between the two loses the last save). Only a regular file is removed.
	if FileAccess.file_exists(_path) and DirAccess.remove_absolute(_path) == OK \
			and DirAccess.rename_absolute(tmp, _path) == OK:
		_rename_fallbacks += 1
		return true
	_remove_tmp()
	return false


func _remove_tmp() -> void:
	if FileAccess.file_exists(tmp_path()):
		DirAccess.remove_absolute(tmp_path())
