extends SceneTree
## A9 film capture (Claude, 2026-12-12): SCRIPTED-INPUT captures of the real game and the two steering
## previews, debug view (F3) on, for the film's Show segment. Run windowed with Movie Maker:
##   Godot_v4.7.2-stable_win64_console.exe --path godot --fixed-fps 30 --write-movie F:/7270/a9-captures/<s>/f.png
##       --script res://tools/capture_a9_film.gd -- <s1|s2|s3>
## s1: main.tscn, seed 7, the archer driven by A/D key events toward the scarecrow nearest the wall (the
##     test_steering_game chase), 50 s, so the packs from 30 s are on screen.
## s2: previews/crowd_preview.tscn (jittered crowd), 16 s.   s3: previews/wall_arrival_preview.tscn, 14 s.
## F3 is sent once, as a real key event (physical and virtual keycode). Nothing else is written.
const DEADZONE := 8.0
var held_key := KEY_NONE
var game: Game

func _initialize() -> void:
	_run.call_deferred()

func _send_key(k: Key, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.physical_keycode = k
	ev.pressed = down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func _hold_key(want: Key) -> void:
	if want == held_key:
		return
	if held_key != KEY_NONE:
		_send_key(held_key, false)
	if want != KEY_NONE:
		_send_key(want, true)
	held_key = want

func _chase() -> void:
	var best: Scarecrow = null
	for e in get_nodes_in_group("enemies"):
		var s := e as Scarecrow
		if s and (best == null or s.position.y > best.position.y):
			best = s
	var want := KEY_NONE
	if best != null:
		var dx := best.position.x - game.archer.position.x
		if dx > DEADZONE:
			want = KEY_D
		elif dx < -DEADZONE:
			want = KEY_A
	_hold_key(want)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var which: String = args[0] if args.size() > 0 else "s1"
	var path: String = {"s1": "res://game/main.tscn", "s2": "res://previews/crowd_preview.tscn",
			"s3": "res://previews/wall_arrival_preview.tscn"}[which]
	var seconds: float = {"s1": 50.0, "s2": 16.0, "s3": 14.0}[which]
	var scene: Node = load(path).instantiate()
	root.add_child(scene)
	await process_frame
	if which == "s1":
		game = scene as Game
		game.reset()
		game.rng.seed = 7
	_send_key(KEY_F3, true)
	await process_frame
	_send_key(KEY_F3, false)
	var frames := int(seconds * 30.0)
	for i in frames:
		if which == "s1":
			_chase()
		await process_frame
	print("capture %s done: %d frames" % [which, frames])
	quit(0)
