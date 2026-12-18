extends Node2D
## The meadow, drawn in code (flat cartoon colours). Revision 12: the castle wall, the gate and Mimi are the
## Blender renders shown by game/keep_view.gd (the Keep node), no longer drawn here.

const MEADOW := Color("6da34d")
const TUFT := Color("5a8f3e")


func _draw() -> void:
	var w := Tuning.VIEW.x
	var top := Tuning.WALL_TOP
	draw_rect(Rect2(0, 0, w, Tuning.VIEW.y), MEADOW)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7                                   # same tufts every run
	for i in 70:
		var p := Vector2(rng.randf_range(0, w), rng.randf_range(0, top - 40))
		draw_line(p, p + Vector2(-3, -7), TUFT, 2.0)
		draw_line(p, p + Vector2(3, -8), TUFT, 2.0)
