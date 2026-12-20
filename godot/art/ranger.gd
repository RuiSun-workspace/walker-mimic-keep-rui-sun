extends Node2D
## Presentation skin on the original keyed cutout. Keep grip and String tracks untouched.
const ART := preload("res://art/field_art.gd")
const BODY := preload("res://art/ranger_body.png")
const BOW := preload("res://art/ranger_bow.png")

func _ready() -> void:
	var body := $Body as Sprite2D
	var bow := $BowPivot/Bow as Sprite2D
	body.texture = BODY
	bow.texture = BOW
	for layer: Sprite2D in [body, bow]:
		layer.scale = Vector2.ONE / 3.0
		layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ART.shadow(self, 27.0, 44.0)
