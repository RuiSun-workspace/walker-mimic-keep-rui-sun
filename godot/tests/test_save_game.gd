extends SceneTree
## A10 run 5: the save file inside the game (CHANGE-BRIEF.md §7, Revision 6). Reads main's mode, state,
## gate_hp and elapsed (at state_changed), main.save_store's public getters, the HUD/SaveNotice label text,
## and files on disk. Writes only setup values earlier tests also write (spawning_enabled,
## gate_damage_enabled, rng.seed after start_mode, the archer's process_mode), calls start_mode() and
## use_save_file() (the injected path).
## Player fixture (printed): the archer is disabled (never moves or fires) in every run.
## Its own save files go under ../scratch-home/save-tests/test_save_game/, never user:// or the real folder.
## Revision 6.9: it lists the player's real user data folder (REAL_APPDATA from scripts/scratch-env.sh)
## read-only at its start and end (relative path, size, SHA-256) and asserts the two listings are equal.
##   ./scripts/run-one.sh test_save_game.gd 60 600   (also 30 and 144)

const MAIN := preload("res://game/main.tscn")
const TICK := 1.0 / 60.0

var passed := 0
var failed := 0
var game: Game
var base := ""
var real_dir := ""
var end_state := -1
var end_gate := -1.0
var end_elapsed := -1.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var real_before := _real_listing_start()
	base = ProjectSettings.globalize_path("res://").path_join("../../scratch-home/save-tests/test_save_game").simplify_path()
	_rm_tree(base)
	DirAccess.make_dir_recursive_absolute(base)
	print("FIXTURE archer disabled (never moves or fires) in every run; save files under %s" % base)

	game = MAIN.instantiate() as Game
	root.add_child(game)
	await process_frame
	game.state_changed.connect(func(s: Game.State) -> void:
		if s != Game.State.PLAYING:
			end_state = s
			end_gate = game.gate_hp
			end_elapsed = game.elapsed)

	await _g1_no_save_in_a_test_session()
	await _g2_encounter_win()
	await _g3_endless_time()
	await _g4_encounter_loss()
	await _g5_warning_on_hud()

	game.queue_free()
	await process_frame
	_rm_tree(base)
	_real_listing_end(real_before)
	print("RESULT test_save_game: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _check(name: String, ok: bool, detail: String = "") -> void:
	if ok:
		passed += 1
		print("PASS %s" % name)
	else:
		failed += 1
		print("FAIL %s  %s" % [name, detail])


func _start(m: Game.Mode, gate_damage: bool, rng_seed: int = -1) -> void:
	game.spawning_enabled = true
	game.gate_damage_enabled = gate_damage
	game.start_mode(m)
	if rng_seed >= 0:
		game.rng.seed = rng_seed
	game.archer.process_mode = Node.PROCESS_MODE_DISABLED
	end_state = -1


func _until_end(cap: float) -> void:
	while game.state == Game.State.PLAYING and game.elapsed < cap:
		await physics_frame


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _bytes(path: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()


func _notice() -> Label:
	return game.get_node("HUD/SaveNotice") as Label


func _rm_tree(p: String) -> void:
	if base == "" or not p.begins_with(base):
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


# ---- the player's real folder, read-only (Revision 6.9) --------------------------------------------------

func _real_listing_start() -> Dictionary:
	var appdata := OS.get_environment("REAL_APPDATA").replace("\\", "/")
	if appdata == "":
		print("REAL_APPDATA is empty: this run was not started through scripts/scratch-env.sh")
		_check("REAL_APPDATA is set (scripts/scratch-env.sh)", false)
		return {}
	real_dir = appdata.path_join("Godot/app_userdata/Mimic Keep")
	print("INFO user:// is %s; the real folder is %s" % [OS.get_user_data_dir(), real_dir])
	_check("user:// is not the player's real folder (the scratch backstop is active)",
			not OS.get_user_data_dir().replace("\\", "/").to_lower().begins_with(real_dir.to_lower()))
	var listing := _listing(real_dir)
	print("INFO real folder at start: %d files" % listing.size())
	return listing


func _real_listing_end(before: Dictionary) -> void:
	if real_dir == "":
		return
	var after := _listing(real_dir)
	var diff: Array[String] = []
	for k: String in before:
		if not after.has(k):
			diff.append("gone %s" % k)
		elif after[k] != before[k]:
			diff.append("changed %s" % k)
	for k: String in after:
		if not before.has(k):
			diff.append("new %s" % k)
	_check("the player's real folder is unchanged from start to end (%d files: path, size, SHA-256)" % after.size(),
			diff.is_empty(), ", ".join(diff))


## relative path -> "size sha256", read-only (FileAccess READ and FileAccess.get_sha256 only).
func _listing(dir: String, rel: String = "") -> Dictionary:
	var out := {}
	var here := dir.path_join(rel) if rel != "" else dir
	if not DirAccess.dir_exists_absolute(here):
		return out
	for f in DirAccess.get_files_at(here):
		var r := rel.path_join(f) if rel != "" else f
		var full := dir.path_join(r)
		var size := -1
		var fa := FileAccess.open(full, FileAccess.READ)
		if fa:
			size = fa.get_length()
			fa.close()
		out[r] = "%d %s" % [size, FileAccess.get_sha256(full)]
	for sub in DirAccess.get_directories_at(here):
		out.merge(_listing(dir, rel.path_join(sub) if rel != "" else sub))
	return out


# ---- G1..G5 ----------------------------------------------------------------------------------------------

func _user_save_state() -> String:
	var parts: Array[String] = []
	for f in ["user://save.json", "user://save.json.tmp", "user://save.json.bad"]:
		parts.append("%s=%s" % [f, FileAccess.get_sha256(f) if FileAccess.file_exists(f) else "absent"])
	return ", ".join(parts)


func _g1_no_save_in_a_test_session() -> void:
	_check("G1 in a test session main.tscn opens no save file (save_store is null)", game.save_store == null)
	var before := _user_save_state()
	print("INFO user:// save files before: %s" % before)
	_start(Game.Mode.ENCOUNTER_2, false)
	await _until_end(91.0)
	var won := game.state == Game.State.WON
	_start(Game.Mode.ENDLESS, true, 3)
	await _until_end(600.0)
	var lost := game.state == Game.State.LOST
	_check("G1 after an Encounter 2 win and an Endless loss with no injected path, user:// save files are as before",
			won and lost and game.save_store == null and _user_save_state() == before,
			"won %s lost %s now %s" % [won, lost, _user_save_state()])


func _g2_encounter_win() -> void:
	var dir := base.path_join("game")
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.path_join("save.json")
	var d := SaveStore.defaults()
	d["records"]["encounter_1"] = {"cleared": true, "best_gate_hp": 50.0}
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d, "\t", false))
	f.close()
	game.use_save_file(path)
	var s := game.save_store
	_check("G2 use_save_file() loads the injected file (encounter_1 best 50)",
			s != null and s.last_load_status() == SaveStore.LoadStatus.OK and s.best_gate_hp("encounter_1") == 50.0)
	print("FIXTURE G2 Encounter 1, gate damage off, archer disabled")
	_start(Game.Mode.ENCOUNTER_1, false)
	await _until_end(91.0)
	var t := SaveStore.new(path)
	t.load_file()
	_check("G2 an Encounter 1 win saves the gate HP at state_changed(WON) as the new best (%.2f > 50)" % end_gate,
			end_state == Game.State.WON and s.write_count() == 1 and t.cleared("encounter_1")
			and t.best_gate_hp("encounter_1") == end_gate and end_gate > 50.0,
			"state %d gate %.4f saved %.4f writes %d" % [end_state, end_gate, t.best_gate_hp("encounter_1"), s.write_count()])


func _g3_endless_time() -> void:
	var s := game.save_store
	var path := s.path()
	print("FIXTURE G3 Endless, rng.seed 3 after start_mode, gate damage on, archer disabled")
	_start(Game.Mode.ENDLESS, true, 3)
	await _until_end(600.0)
	var first := end_elapsed
	var t := SaveStore.new(path)
	t.load_file()
	# Revision 8: the file text is the full-precision decimal of game.elapsed at state_changed(LOST); the
	# store's value is what that text reads back as (equal to the reloaded file, exactly).
	var want_text := "\"best_time\": %s" % JSON.stringify(first, "", false, true)
	var file_text := FileAccess.get_file_as_string(path)
	print("INFO G3 game.elapsed at state_changed(LOST) %.17f, written as %s; store %.17f, reloaded file %.17f" % [
		first, want_text, s.endless_best_time(), t.endless_best_time()])
	_check("G3 an Endless loss saves game.elapsed at state_changed(LOST): the file holds its full-precision decimal, and the store equals the reloaded file (%.4f s)" % first,
			end_state == Game.State.LOST and s.write_count() == 2 and file_text.contains(want_text)
			and s.endless_best_time() == t.endless_best_time() and first > 0.0,
			"state %d elapsed %.17f store %.17f saved %.17f writes %d" % [end_state, first, s.endless_best_time(),
			t.endless_best_time(), s.write_count()])
	var bytes := _bytes(path)
	_start(Game.Mode.ENDLESS, true, 3)
	await _until_end(600.0)
	_check("G3 the same Endless run again (same seed, same %.4f s) is no new record: no write, file unchanged" % end_elapsed,
			end_state == Game.State.LOST and end_elapsed == first and s.write_count() == 2 and _bytes(path) == bytes)


func _g4_encounter_loss() -> void:
	var s := game.save_store
	var bytes := _bytes(s.path())
	print("FIXTURE G4 Encounter 2, gate damage on, archer disabled")
	_start(Game.Mode.ENCOUNTER_2, true)
	await _until_end(91.0)
	_check("G4 an Encounter 2 loss saves nothing (after %.2f s)" % end_elapsed,
			end_state == Game.State.LOST and s.write_count() == 2 and _bytes(s.path()) == bytes and not s.cleared("encounter_2"))
	_check("G4 no warning was shown in G2-G4", s.warning_count() == 0 and _notice().text == "")


func _g5_warning_on_hud() -> void:
	var dir := base.path_join("corrupt")
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.path_join("save.json")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("{ not json")
	f.close()
	print("FIXTURE G5 PROTOTYPE, gate damage off, archer disabled, a corrupt save injected")
	game.use_save_file(path)
	_start(Game.Mode.PROTOTYPE, false)
	await process_frame
	await process_frame
	var shown := _notice().text
	_check("G5 a corrupt save is announced once on the HUD (SaveNotice) and kept as save.json.bad",
			shown == SaveStore.WARN_CORRUPT and game.save_store.warning_count() == 1
			and FileAccess.file_exists(path + ".bad"), "notice '%s'" % shown)
	await _ticks(int(11.0 / TICK))
	_check("G5 the game keeps playing, and the notice is gone after 10 s (elapsed %.2f s)" % game.elapsed,
			game.state == Game.State.PLAYING and game.elapsed > 10.5 and _notice().text == "", "notice '%s'" % _notice().text)
