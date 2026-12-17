extends SceneTree
## A10 run 5: the save file rules of CHANGE-BRIEF.md §7 with Revision 6, on SaveStore directly (not
## frame-counted). Reads only SaveStore's public getters and the files on disk. Every file it writes is
## under ../scratch-home/save-tests/test_save_file/ (next to the repository), never user:// and never the
## player's real folder; it removes only files and folders it created there.
##   ./scripts/run-one.sh test_save_file.gd 60

var passed := 0
var failed := 0
var base := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	base = ProjectSettings.globalize_path("res://").path_join("../../scratch-home/save-tests/test_save_file").simplify_path()
	print("FIXTURE test folder %s" % base)
	_check("the test folder is outside user:// (%s)" % OS.get_user_data_dir(),
			not base.to_lower().begins_with(OS.get_user_data_dir().to_lower()))
	_rm_tree(base)
	DirAccess.make_dir_recursive_absolute(base)
	_measure()
	_f1_round_trip()
	_f2_missing()
	_f3_corrupt()
	_f3b_whole_file_first()
	_f4_newer()
	_f5_version_required()
	_f6_unwritable()
	_f7_tmp_then_rename()
	_f8_records()
	_f9_volume()
	_f10_level_slots()
	_f11_memory_is_what_the_file_reads_back()
	_rm_tree(base)
	print("RESULT test_save_file: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _check(name: String, ok: bool, detail: String = "") -> void:
	if ok:
		passed += 1
		print("PASS %s" % name)
	else:
		failed += 1
		print("FAIL %s  %s" % [name, detail])


# ---- helpers -----------------------------------------------------------------------------------------

## A fresh, empty folder for one case.
func _dir(name: String) -> String:
	var d := base.path_join(name)
	_rm_tree(d)
	DirAccess.make_dir_recursive_absolute(d)
	return d


## Removes a file or folder tree, only inside this test's folder.
func _rm_tree(p: String) -> void:
	if not p.begins_with(base):
		push_error("refusing to remove %s" % p)
		return
	if DirAccess.dir_exists_absolute(p):
		var d := DirAccess.open(p)
		for f in d.get_files():
			DirAccess.remove_absolute(p.path_join(f))
		for sub in d.get_directories():
			_rm_tree(p.path_join(sub))
		DirAccess.remove_absolute(p)
	elif FileAccess.file_exists(p):
		DirAccess.remove_absolute(p)


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _bytes(path: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()


## A valid version-1 save as a Dictionary.
func _v1() -> Dictionary:
	return SaveStore.defaults()


## The text of a version-1 file with one field replaced by raw JSON text (`keys` is the path to it).
func _v1_with(keys: Array, raw: String) -> String:
	var d := _v1()
	var node: Dictionary = d
	for i in keys.size() - 1:
		node = node[keys[i]]
	node[keys[-1]] = 777777
	return JSON.stringify(d, "\t").replace("777777", raw)


func _store(dir: String) -> SaveStore:
	return SaveStore.new(dir.path_join("save.json"))


func _is_defaults(s: SaveStore) -> bool:
	var ok := s.endless_best_time() == 0.0 and s.master_volume() == 1.0
	for slot in SaveStore.SLOTS:
		ok = ok and not s.cleared(slot) and s.best_gate_hp(slot) == 0.0
	return ok


# ---- measurements (information) ------------------------------------------------------------------------

func _measure() -> void:
	var j := JSON.new()
	var e1 := j.parse('{"i": 1, "f": 1.5}')
	var d: Dictionary = j.data if e1 == OK else {}
	print("INFO JSON number types (parse %s): 1 -> %s, 1.5 -> %s" % [error_string(e1),
			type_string(typeof(d.get("i"))), type_string(typeof(d.get("f")))])
	var e2 := j.parse('{"big": 1e999}')
	print("INFO JSON 1e999: parse %s, value %s" % [error_string(e2), str(j.data) if e2 == OK else "-"])
	var x := 61.28333333333333
	print("INFO JSON.stringify(%.14f, full_precision) = %s; default = %s" % [x,
			JSON.stringify(x, "", false, true), JSON.stringify(x)])
	var dir := _dir("measure")
	var dir_as_file := dir.path_join("a_folder")
	DirAccess.make_dir_recursive_absolute(dir_as_file)
	print("INFO FileAccess.file_exists(<a folder>) = %s" % FileAccess.file_exists(dir_as_file))


# ---- F1..F10 -------------------------------------------------------------------------------------------

func _f1_round_trip() -> void:
	var dir := _dir("f1")
	var s := _store(dir)
	var st := s.load_file()
	var long_time := 61.28333333333333
	s.record_run("encounter_1", true, 73.25, 90.0167)
	s.record_run("encounter_2", true, 12.5, 90.0167)
	s.record_run("endless", false, 0.0, long_time)
	s.set_master_volume(0.35)
	var t := SaveStore.new(dir.path_join("save.json"))
	var st2 := t.load_file()
	var text := FileAccess.get_file_as_string(dir.path_join("save.json"))
	print("INFO F1 file:\n%s" % text)
	_check("F1 round trip: a missing file loads MISSING; after 4 writes a new store loads OK with every value exact",
			st == SaveStore.LoadStatus.MISSING and s.write_count() == 4 and st2 == SaveStore.LoadStatus.OK
			and t.cleared("encounter_1") and t.best_gate_hp("encounter_1") == 73.25
			and t.cleared("encounter_2") and t.best_gate_hp("encounter_2") == 12.5
			and t.endless_best_time() == long_time and t.master_volume() == 0.35
			and not t.cleared("level_1") and not t.cleared("level_2") and t.warning_count() == 0,
			"status %d/%d writes %d endless %.14f" % [st, st2, s.write_count(), t.endless_best_time()])
	_check("F1 the file is JSON with \"version\": 1 and no leftover save.json.tmp",
			text.contains("\"version\": 1") and not FileAccess.file_exists(dir.path_join("save.json.tmp")))


func _f2_missing() -> void:
	var dir := _dir("f2")
	var s := _store(dir)
	var st := s.load_file()
	_check("F2 missing: MISSING, defaults, no warning, loading creates no file",
			st == SaveStore.LoadStatus.MISSING and _is_defaults(s) and s.warning_count() == 0
			and DirAccess.get_files_at(dir).is_empty() and s.saving_enabled())
	s.record_run("encounter_1", true, 42.0, 90.0)
	var t := _store(dir)
	_check("F2 the first save creates save.json, which loads OK",
			t.load_file() == SaveStore.LoadStatus.OK and t.best_gate_hp("encounter_1") == 42.0)


func _f3_corrupt() -> void:
	var kinds := [
		["not JSON", "{ this is not json"],
		["empty file", ""],
		["an array, not an object", "[1, 2, 3]"],
		["version is a string", _v1_with(["version"], "\"1\"")],
		["version 0", _v1_with(["version"], "0")],
		["version 1.5", _v1_with(["version"], "1.5")],
		["version true", _v1_with(["version"], "true")],
		["a slot missing (level_2)", JSON.stringify(_drop(_v1(), ["records", "level_2"]))],
		["master_volume missing", JSON.stringify(_drop(_v1(), ["settings", "master_volume"]))],
		["cleared is a string", _v1_with(["records", "encounter_1", "cleared"], "\"yes\"")],
		["best_gate_hp 101", _v1_with(["records", "encounter_1", "best_gate_hp"], "101")],
		["best_gate_hp -1", _v1_with(["records", "encounter_1", "best_gate_hp"], "-1")],
		["best_time -1", _v1_with(["endless", "best_time"], "-1")],
		["best_time 1e999", _v1_with(["endless", "best_time"], "1e999")],
		["master_volume 1.5", _v1_with(["settings", "master_volume"], "1.5")],
		["an unknown extra key (Revision 6.2)", _v1_with(["extra"], "1")],
		["cleared false with best 50 (Revision 6.3)", _v1_with(["records", "encounter_2", "best_gate_hp"], "50")],
		["cleared true with best 0 (Revision 6.3)", _v1_with(["records", "encounter_2", "cleared"], "true")],
	]
	var i := 0
	for k: Array in kinds:
		i += 1
		var dir := _dir("f3_%02d" % i)
		var path := dir.path_join("save.json")
		_write(path, k[1])
		var original := _bytes(path)
		var s := SaveStore.new(path)
		var st := s.load_file()
		var bad_ok := _bytes(path + ".bad") == original and not FileAccess.file_exists(path)
		var first := st == SaveStore.LoadStatus.CORRUPT and s.warning_count() == 1 and _is_defaults(s) \
				and bad_ok and s.saving_enabled() and s.warning_text() == SaveStore.WARN_CORRUPT
		s.record_run("encounter_2", true, 40.0, 90.0)
		var t := SaveStore.new(path)
		var after := t.load_file() == SaveStore.LoadStatus.OK and t.best_gate_hp("encounter_2") == 40.0
		_check("F3 corrupt (%s): CORRUPT, warned once, defaults, kept byte for byte as save.json.bad; saving works afterwards" % k[0],
				first and after, "status %d warnings %d bad_ok %s saving %s after %s" % [st, s.warning_count(), bad_ok, s.saving_enabled(), after])
	# An older .bad is replaced (Revision 6.4).
	var dir := _dir("f3_old_bad")
	var path := dir.path_join("save.json")
	_write(path + ".bad", "an older bad file")
	_write(path, "not json either")
	var s := SaveStore.new(path)
	s.load_file()
	_check("F3 an existing save.json.bad is replaced by the newer bad file (Revision 6.4)",
			FileAccess.get_file_as_string(path + ".bad") == "not json either" and s.warning_text() == SaveStore.WARN_CORRUPT)


func _drop(d: Dictionary, keys: Array) -> Dictionary:
	var node: Dictionary = d
	for i in keys.size() - 1:
		node = node[keys[i]]
	node.erase(keys[-1])
	return d


func _f3b_whole_file_first() -> void:
	var dir := _dir("f3b")
	var path := dir.path_join("save.json")
	var d := _v1()
	d["records"]["encounter_1"] = {"cleared": true, "best_gate_hp": 88.0}
	d["endless"]["best_time"] = 120.0
	d["settings"]["master_volume"] = 2.0          # the last field is bad
	_write(path, JSON.stringify(d, "\t", false))
	var s := SaveStore.new(path)
	var st := s.load_file()
	_check("F3b the whole file is checked before live state changes: a bad last field leaves no earlier field loaded",
			st == SaveStore.LoadStatus.CORRUPT and _is_defaults(s),
			"status %d encounter_1 %.2f endless %.2f" % [st, s.best_gate_hp("encounter_1"), s.endless_best_time()])


func _f4_newer() -> void:
	for text: String in ['{"version": 2, "records": "garbage"}', '{"version": 2}', '{"version": 3.0, "x": [1]}']:
		var dir := _dir("f4")
		var path := dir.path_join("save.json")
		_write(path, text)
		var before := _bytes(path)
		var mtime := FileAccess.get_modified_time(path)
		var s := SaveStore.new(path)
		var st := s.load_file()
		var first := st == SaveStore.LoadStatus.NEWER and s.warning_count() == 1 and _is_defaults(s) \
				and not s.saving_enabled() and not FileAccess.file_exists(path + ".bad") and s.warning_text() == SaveStore.WARN_NEWER
		var r1 := s.record_run("encounter_1", true, 50.0, 90.0)
		var r2 := s.record_run("endless", false, 0.0, 99.0)
		var r3 := s.set_master_volume(0.2)
		_check("F4 newer version (%s): NEWER, warned once, defaults, no .bad; records stay in memory but the file is never written" % text,
				first and r1 and r2 and r3 and s.best_gate_hp("encounter_1") == 50.0 and s.endless_best_time() == 99.0
				and _bytes(path) == before and FileAccess.get_modified_time(path) == mtime
				and not FileAccess.file_exists(path + ".tmp") and s.write_count() == 0 and s.warning_count() == 1,
				"status %d warnings %d saving %s writes %d" % [st, s.warning_count(), s.saving_enabled(), s.write_count()])


func _f5_version_required() -> void:
	var dir := _dir("f5")
	var path := dir.path_join("save.json")
	_write(path, JSON.stringify(_drop(_v1(), ["version"])))
	var s := SaveStore.new(path)
	_check("F5 a file with every v1 field but no \"version\" is CORRUPT",
			s.load_file() == SaveStore.LoadStatus.CORRUPT and FileAccess.file_exists(path + ".bad"))


func _f6_unwritable() -> void:
	# (a) inside a folder that does not exist (Godot does not create parent folders)
	var dir := _dir("f6a")
	var path := dir.path_join("no_such_dir").path_join("save.json")
	var s := SaveStore.new(path)
	var st := s.load_file()
	var r := [s.record_run("encounter_1", true, 50.0, 90.0), s.record_run("encounter_1", true, 60.0, 90.0),
		s.record_run("endless", false, 0.0, 30.0)]
	_check("F6a unwritable (missing folder): warned once over three failed saves, values kept in memory, nothing created",
			st == SaveStore.LoadStatus.MISSING and r == [true, true, true] and s.warning_count() == 1
			and s.warning_text() == SaveStore.WARN_UNWRITABLE and not s.last_write_ok() and s.write_count() == 0
			and s.best_gate_hp("encounter_1") == 60.0 and s.endless_best_time() == 30.0
			and not DirAccess.dir_exists_absolute(dir.path_join("no_such_dir")),
			"status %d warnings %d last_ok %s" % [st, s.warning_count(), s.last_write_ok()])
	# (b) save.json.tmp is a folder: the temporary file cannot be opened; save.json must stay as it was
	dir = _dir("f6b")
	path = dir.path_join("save.json")
	var d := _v1()
	d["records"]["encounter_1"] = {"cleared": true, "best_gate_hp": 20.0}
	_write(path, JSON.stringify(d, "\t", false))
	var before := _bytes(path)
	DirAccess.make_dir_recursive_absolute(path + ".tmp")
	_write(dir.path_join("save.json.tmp").path_join("keep.txt"), "x")
	s = SaveStore.new(path)
	st = s.load_file()
	var r1 := s.record_run("encounter_1", true, 70.0, 90.0)
	var r2 := s.record_run("encounter_1", true, 80.0, 90.0)
	_check("F6b unwritable (save.json.tmp is a folder): warned once, values in memory, save.json byte for byte unchanged",
			st == SaveStore.LoadStatus.OK and r1 and r2 and s.warning_count() == 1 and not s.last_write_ok()
			and s.best_gate_hp("encounter_1") == 80.0 and _bytes(path) == before
			and DirAccess.dir_exists_absolute(path + ".tmp"),
			"status %d warnings %d" % [st, s.warning_count()])
	# (c) save.json is a non-empty folder
	dir = _dir("f6c")
	path = dir.path_join("save.json")
	DirAccess.make_dir_recursive_absolute(path)
	_write(path.path_join("keep.txt"), "x")
	s = SaveStore.new(path)
	st = s.load_file()
	var rr := [s.record_run("encounter_2", true, 33.0, 90.0), s.record_run("endless", false, 0.0, 12.0)]
	print("INFO F6c save.json is a folder: load status %d, saving %s, last_write_ok %s, warnings %s, tmp left %s" % [st,
			s.saving_enabled(), s.last_write_ok(), s.warnings(), FileAccess.file_exists(path + ".tmp")])
	_check("F6c unwritable (save.json is a folder): warned once, values in memory, the folder untouched, no .tmp left",
			rr == [true, true] and s.warning_count() == 1 and s.best_gate_hp("encounter_2") == 33.0
			and s.endless_best_time() == 12.0 and FileAccess.file_exists(path.path_join("keep.txt"))
			and not FileAccess.file_exists(path + ".tmp"))


func _f7_tmp_then_rename() -> void:
	var dir := _dir("f7")
	var path := dir.path_join("save.json")
	var d := _v1()
	d["records"]["encounter_1"] = {"cleared": true, "best_gate_hp": 20.0}
	_write(path, JSON.stringify(d, "\t", false))
	_write(path + ".tmp", "a leftover temporary file")       # Revision 6.7: overwritten by the next save
	var s := SaveStore.new(path)
	var st := s.load_file()
	var r := s.record_run("encounter_1", true, 70.0, 90.0)
	var t := SaveStore.new(path)
	print("INFO F7 rename over an existing save.json: rename_fallbacks %d (0 = DirAccess.rename_absolute replaced the file)" % s.rename_fallbacks())
	_check("F7 tmp then rename: the save replaces an existing save.json, the leftover .tmp is gone, the new file loads",
			st == SaveStore.LoadStatus.OK and r and s.last_write_ok() and s.write_count() == 1
			and not FileAccess.file_exists(path + ".tmp") and t.load_file() == SaveStore.LoadStatus.OK
			and t.best_gate_hp("encounter_1") == 70.0,
			"status %d ok %s tmp %s" % [st, s.last_write_ok(), FileAccess.file_exists(path + ".tmp")])


func _f8_records() -> void:
	var dir := _dir("f8")
	var path := dir.path_join("save.json")
	var s := SaveStore.new(path)
	s.load_file()
	var lines: Array[String] = []
	var ok := true
	# [description, slot, won, gate_hp, elapsed, expect new record]
	var steps := [
		["encounter_1 won with 50", "encounter_1", true, 50.0, 90.0, true],
		["encounter_1 won with 40", "encounter_1", true, 40.0, 90.0, false],
		["encounter_1 won with 50 again", "encounter_1", true, 50.0, 90.0, false],
		["encounter_1 won with 60", "encounter_1", true, 60.0, 90.0, true],
		["encounter_1 lost", "encounter_1", false, 0.0, 40.0, false],
		["encounter_2 lost with 30 left", "encounter_2", false, 30.0, 40.0, false],
		["endless 30 s", "endless", false, 0.0, 30.0, true],
		["endless 20 s", "endless", false, 0.0, 20.0, false],
		["endless 30 s again", "endless", false, 0.0, 30.0, false],
		["endless 31 s", "endless", false, 0.0, 31.0, true],
		["prototype won", "", true, 100.0, 90.0, false],
		["level_1 won with 80", "level_1", true, 80.0, 90.0, true],
	]
	for step: Array in steps:
		var before := _bytes(path)
		var writes := s.write_count()
		var got := s.record_run(step[1], step[2], step[3], step[4])
		var wrote := s.write_count() == writes + 1 and _bytes(path) != before
		var unchanged := s.write_count() == writes and _bytes(path) == before
		var good: bool = got == step[5] and (wrote if step[5] else unchanged)
		ok = ok and good
		lines.append("%s -> %s%s" % [step[0], "record, written" if got and wrote else ("no record, file unchanged" if unchanged else "?"), "" if good else " (WRONG)"])
	print("INFO F8 %s" % "; ".join(lines))
	var t := SaveStore.new(path)
	t.load_file()
	_check("F8 only a new record is saved: a better win or a longer Endless time; never a loss, an equal or worse result, or the prototype",
			ok and t.best_gate_hp("encounter_1") == 60.0 and not t.cleared("encounter_2") and t.endless_best_time() == 31.0
			and t.best_gate_hp("level_1") == 80.0 and s.warning_count() == 0)


func _f9_volume() -> void:
	var dir := _dir("f9")
	var path := dir.path_join("save.json")
	var s := SaveStore.new(path)
	s.load_file()
	var a := s.set_master_volume(0.25)
	var bytes := _bytes(path)
	var b := s.set_master_volume(0.25)
	var t := SaveStore.new(path)
	t.load_file()
	_check("F9 the volume is saved when it changes, and not when it is set to the same value",
			a and not b and s.write_count() == 1 and _bytes(path) == bytes and t.master_volume() == 0.25)


func _f10_level_slots() -> void:
	var dir := _dir("f10")
	var path := dir.path_join("save.json")
	var s := SaveStore.new(path)
	s.load_file()
	s.record_run("encounter_1", true, 10.0, 90.0)
	var text := FileAccess.get_file_as_string(path)
	_check("F10 the file holds level_1 and level_2 slots (not cleared) before the levels exist",
			text.contains("\"level_1\"") and text.contains("\"level_2\"") and not s.cleared("level_1") and not s.cleared("level_2"))
	var d := _v1()
	d["records"]["level_1"] = {"cleared": true, "best_gate_hp": 55.0}
	_write(path, JSON.stringify(d))
	var t := SaveStore.new(path)
	_check("F10 a valid level_1 record loads", t.load_file() == SaveStore.LoadStatus.OK and t.cleared("level_1")
			and t.best_gate_hp("level_1") == 55.0)
	_write(path, _v1_with(["records", "level_2", "best_gate_hp"], "\"x\""))
	var u := SaveStore.new(path)
	_check("F10 a bad level_2 slot makes the file corrupt", u.load_file() == SaveStore.LoadStatus.CORRUPT)


## Revision 8 (run 6): Godot 4.7.2's JSON parser reads some full-precision decimals back as the
## neighbouring double. Both values were measured in run 6 (test_front_door T6, Endless best at 60 and
## 30 fps). For each: the value is pinned as one that does not round-trip; after a record, the file text
## holds JSON.stringify(value, "", false, true) of the recorded value exactly; and the store's value
## equals what a new store reloads from the file, exactly.
## The doubles are built as the game builds Endless time, a sum of n physics steps of 1/60 s (103 steps
## at 60 fps, 105 at 30 fps in run 6). A GDScript literal such as 1.7166666666666655 cannot be used: the
## script parser reads it to the neighbouring double too (measured, run 6).
func _f11_memory_is_what_the_file_reads_back() -> void:
	for want: Array in [[103, "1.7166666666666655"], [105, "1.7499999999999987"]]:
		var v := 0.0
		for i in int(want[0]):
			v += 1.0 / 60.0
		var txt := JSON.stringify(v, "", false, true)
		var parsed := float(JSON.parse_string(txt))
		print("INFO F11 %d steps of 1/60: %.17f, full-precision text %s, which parses back as %.17f" % [want[0], v, txt, parsed])
		_check("F11 %s (the sum of %d steps) does not round-trip through Godot 4.7.2's JSON (regression pin)" % [want[1], want[0]],
				txt == want[1] and parsed != v, "text %s parsed %.17f" % [txt, parsed])
		var dir := _dir("f11_%s" % txt.replace(".", "_"))
		var s := _store(dir)
		s.load_file()
		# Each record's text is read right after its own write. A later write re-serialises the value the
		# store adopted (Revision 8), so the earlier field's text moves to the read-back decimal (printed).
		var path := dir.path_join("save.json")
		var made := s.record_run("endless", false, 0.0, v)
		var text_endless := FileAccess.get_file_as_string(path)
		var made_gate := s.record_run("encounter_1", true, v, 90.0)
		var text := FileAccess.get_file_as_string(path)
		var later := text.substr(text.find("\"best_time\""), 40).get_slice("\n", 0).strip_edges()
		var t := _store(dir)
		t.load_file()
		print("INFO F11 recorded %.17f: memory %.17f / %.17f, reloaded %.17f / %.17f (Endless / Encounter 1 gate)" % [
			v, s.endless_best_time(), s.best_gate_hp("encounter_1"), t.endless_best_time(), t.best_gate_hp("encounter_1")])
		print("INFO F11 Endless text after its own write: \"best_time\": %s; after the next write: %s" % [txt, later])
		_check("F11 %s: right after each record the file text is the exact full-precision decimal of the recorded value (best_time, then best_gate_hp)" % txt,
				made and made_gate and text_endless.contains("\"best_time\": %s" % txt) and text.contains("\"best_gate_hp\": %s" % txt))
		_check("F11 %s: after the write the store's values equal the reloaded file exactly (Revision 8)" % txt,
				s.endless_best_time() == t.endless_best_time() and s.best_gate_hp("encounter_1") == t.best_gate_hp("encounter_1")
				and t.last_load_status() == SaveStore.LoadStatus.OK,
				"memory %.17f/%.17f reload %.17f/%.17f" % [s.endless_best_time(), s.best_gate_hp("encounter_1"),
				t.endless_best_time(), t.best_gate_hp("encounter_1")])
