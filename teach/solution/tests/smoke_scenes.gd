extends SceneTree
## Smoke run, not an exercise check: it asserts nothing about steering. It loads every scene, runs
## each for TICKS physics ticks through the real loop (the scene's own Coordinator moves the agents),
## and prints one line per scene: how many agents, how many moved, whether every position is finite.
## It exits 1 only if a scene fails to load; otherwise 0.
##   GODOT_PROJECT=teach/solution ./scripts/run-test.sh smoke_scenes.gd 60

const SCENES := [
	"res://scenes/crowd_scene.tscn",
	"res://scenes/pair_scene.tscn",
	"res://scenes/seek_scene.tscn",
	"res://scenes/turn_scene.tscn",
	"res://scenes/order_scene.tscn",
	"res://scenes/wall_scene.tscn",
]
const TICKS := 240


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var load_failures := 0
	for path: String in SCENES:
		var packed := load(path) as PackedScene
		if packed == null:
			load_failures += 1
			print("SMOKE %s  could not be loaded" % path)
			continue
		await physics_frame
		var scene := packed.instantiate()
		root.add_child(scene)
		var agents: Array[Agent] = []
		for c in scene.get_node("Agents").get_children():
			if c is Agent:
				agents.append(c)
		var start := PackedVector2Array()
		for a in agents:
			start.append(a.position)
		for t in TICKS:
			await physics_frame
		var moved := 0
		var finite := true
		for i in agents.size():
			if agents[i].position != start[i]:
				moved += 1
			finite = finite and agents[i].position.is_finite()
		print("SMOKE %-17s agents %2d  moved %2d  all positions finite: %s" % [
			path.get_file(), agents.size(), moved, "yes" if finite else "NO"])
		scene.queue_free()
		await process_frame
	print("RESULT smoke_scenes: %d scenes run for %d ticks, %d failed to load" % [
		SCENES.size() - load_failures, TICKS, load_failures])
	quit(1 if load_failures > 0 else 0)
