extends Node2D
## Baked field. No screen shader, extra lights or runtime random draws.
const FIELD := preload("res://art/meadow.png")

func _draw() -> void:
	draw_texture(FIELD, Vector2.ZERO)
