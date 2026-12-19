extends SceneTree
## Revision 12 captures of the wooden shield's own burning (viewport images only, never a screen grab).
## Window run with the scratch user:// folder:
##   source scripts/scratch-env.sh && godot --path godot --script res://tools/capture_shield_burn.gd
## Four shields side by side: just lit, 40 % burnt, 80 % burnt, and 60 % burnt then put out by ice; a
## burning straw scarecrow on the right for comparison. The progress is set through the capture only
## (shield_durability since run 8b), the way a fixture would; these are scripted captures, not play.

const OUT := "res://../evidence/a10-look/shield/"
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
	var full := Tuning.SHIELD_DURABILITY           # A10 run 8b: Revision 15.1 durability (was 5 s of burning)
	var lit := g.spawn_scarecrow(Vector2(240, 300), &"shield")
	var mid := g.spawn_scarecrow(Vector2(440, 300), &"shield")
	var late := g.spawn_scarecrow(Vector2(640, 300), &"shield")
	var out := g.spawn_scarecrow(Vector2(840, 300), &"shield")
	var straw := g.spawn_scarecrow(Vector2(1040, 300), &"scarecrow")
	for s in [lit, mid, late, out, straw]:
		s.set_physics_process(false)               # hold them in place for the picture
		s.hit(Tuning.ARROW_DAMAGE, &"fire")
	mid.set("shield_durability", full * 0.6)
	late.set("shield_durability", full * 0.2)
	out.set("shield_durability", full * 0.4)
	for i in 30:
		await physics_frame
	out.hit(Tuning.ARROW_DAMAGE, &"ice")
	for i in 26:                                   # ~0.43 s: the ice burst is gone, the wisp is rising
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT + "01_full.png"))
	var c := img.get_region(Rect2i(170, 230, 940, 130))
	c.resize(1880, 260, Image.INTERPOLATE_NEAREST)
	c.save_png(ProjectSettings.globalize_path(OUT + "02_row_2x.png"))
	quit(0)
