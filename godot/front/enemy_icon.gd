extends Control
## Enemy cards reuse the same Blender poses as the field.
const ART := preload("res://art/field_art.gd")
const BODY := preload("res://game/enemy_body.gd")

@export var look: StringName = &"scarecrow"


func _ready() -> void:
	custom_minimum_size = Vector2(72, 88)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var centre := Vector2(36, 44)
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"                # enemy_body.gd reads its sibling ../Sprite's frame
	ART.hay(sprite, false)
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
