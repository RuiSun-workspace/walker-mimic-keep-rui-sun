extends SceneTree
## A9 Step D pre-check (prompt-2c asked for it): on this Godot build, does a child with
## PROCESS_MODE_ALWAYS keep running _process and _unhandled_input under a parent set to
## PROCESS_MODE_DISABLED (what main.gd:119 does to World at game over), and under a paused tree?
## Run: godot --headless --fixed-fps 60 --path godot --script <abs path to this file>

class Probe extends Node2D:
	var processed := 0
	var inputs := 0
	func _process(_d: float) -> void:
		processed += 1
	func _unhandled_input(e: InputEvent) -> void:
		var k := e as InputEventKey
		if k and k.pressed and k.physical_keycode == KEY_F3:
			inputs += 1

func _initialize() -> void:
	_run.call_deferred()

func _press_f3() -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_F3
	ev.keycode = KEY_F3
	ev.pressed = true
	Input.parse_input_event(ev)
	var up := ev.duplicate() as InputEventKey
	up.pressed = false
	Input.parse_input_event(up)

func _case(label: String, child_mode: int, disable_parent: bool, pause: bool) -> void:
	var parent := Node2D.new()
	var p := Probe.new()
	p.process_mode = child_mode
	parent.add_child(p)
	root.add_child(parent)
	await process_frame
	if disable_parent:
		parent.process_mode = Node.PROCESS_MODE_DISABLED
	paused = pause
	var before_p := p.processed
	for i in 10:
		_press_f3()
		await process_frame
	print("%-44s _process calls %2d of 10, F3 presses seen %2d of 10" % [label, p.processed - before_p, p.inputs])
	paused = false
	parent.queue_free()
	await process_frame

func _run() -> void:
	print("Godot ", Engine.get_version_info().string)
	await _case("INHERIT child, parent running", Node.PROCESS_MODE_INHERIT, false, false)
	await _case("INHERIT child, parent DISABLED", Node.PROCESS_MODE_INHERIT, true, false)
	await _case("ALWAYS child, parent DISABLED", Node.PROCESS_MODE_ALWAYS, true, false)
	await _case("ALWAYS child, tree paused", Node.PROCESS_MODE_ALWAYS, false, true)
	await _case("ALWAYS child, parent DISABLED and tree paused", Node.PROCESS_MODE_ALWAYS, true, true)
	quit(0)
