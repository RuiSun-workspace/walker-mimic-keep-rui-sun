extends SceneTree
## Revision 12 captures of the Blender-rendered wall, gate and Mimi in the running game (viewport images
## only). Window run with the scratch user:// folder:
##   source scripts/scratch-env.sh && godot --path godot --script res://tools/capture_keep.gd
## gate_hp is set by the capture (as a fixture would) to show the gate's three looks; scripted, not play.

const OUT := "res://../evidence/a10-look/keep/"
const MAIN := preload("res://game/main.tscn")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var g := MAIN.instantiate() as Game
	g.spawning_enabled = false
	root.add_child(g)
	for i in 3:
		await process_frame
	var sh := g.spawn_scarecrow(Vector2(560, 380), &"shield")
	g.spawn_scarecrow(Vector2(760, 250), &"scarecrow")
	g.spawn_scarecrow(Vector2(330, 200), &"iron")
	g.spawn_scarecrow(Vector2(960, 330), &"slime")
	sh.hit(Tuning.ARROW_DAMAGE, &"fire")
	for i in 60:
		await physics_frame
	for hp in [100.0, 50.0, 20.0]:
		g.set("gate_hp", hp)
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png(ProjectSettings.globalize_path(OUT + "gate_%d.png" % int(hp)))
		print("wrote gate_%d.png" % int(hp))
	quit(0)
