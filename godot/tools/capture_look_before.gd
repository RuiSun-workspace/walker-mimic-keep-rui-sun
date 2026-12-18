extends SceneTree
## Viewport capture of the current scene look (wall, gate, Mimi) and a burning wooden shield, before the
## shield-burn and scene-look change. Window run with the scratch user:// folder:
##   source scripts/scratch-env.sh && godot --path godot --script res://tools/capture_look_before.gd
## Scripted capture, not play.

const OUT := "res://../evidence/a10-look/before/"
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
	var a := g.spawn_scarecrow(Vector2(420, 300), &"shield")
	var b := g.spawn_scarecrow(Vector2(860, 300), &"scarecrow")
	a._apply_element(&"fire")
	b._apply_element(&"fire")
	for i in 40:
		await physics_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT + "01_full.png"))
	var c := img.get_region(Rect2i(340, 220, 600, 160))
	c.resize(1200, 320, Image.INTERPOLATE_NEAREST)
	c.save_png(ProjectSettings.globalize_path(OUT + "02_shield_vs_straw_2x.png"))
	quit(0)
