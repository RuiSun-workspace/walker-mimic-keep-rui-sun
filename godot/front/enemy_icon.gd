extends Control
## A10 run 6: an enemy's icon on the enemy card (CHANGE-BRIEF.md §2.5). It reuses the game's own looks,
## so the card shows what the player will meet: the straw walk sheet's first frame
## (assets/sprites/scarecrow_walk.png) and, for the new types, game/enemy_body.gd's stand-in drawing
## (iron and the slime replace the straw sprite; the shield is drawn over it). No new image.

const SHEET := preload("res://assets/sprites/scarecrow_walk.png")
const BODY := preload("res://game/enemy_body.gd")

@export var look: StringName = &"scarecrow"


func _ready() -> void:
	custom_minimum_size = Vector2(72, 88)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var centre := Vector2(36, 44)
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"                # enemy_body.gd reads its sibling ../Sprite's frame
	sprite.texture = SHEET
	sprite.hframes = 4
	sprite.position = centre
	sprite.visible = look == &"scarecrow" or look == &"shield"
	add_child(sprite)
	if look != &"scarecrow":
		var body := Node2D.new()
		body.name = "Body"
		body.set_script(BODY)
		body.set("look", look)
		body.position = centre
		add_child(body)
