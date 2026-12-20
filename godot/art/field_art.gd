extends RefCounted
## One shared 4 x 3 atlas, at 4x sampling. Logical cells remain 64 x 80.
const SHEET := preload("res://art/bestiary.png")
const SHADE := preload("res://art/contact.svg")
const CELL := Vector2(256, 320)
const IRON := 0
const SLIME := 1
const HAY := 2

static func shadow(node: Node2D, height: float, width: float) -> void:
	var s := Sprite2D.new()
	s.name = &"Contact"
	s.texture = SHADE
	s.show_behind_parent = true
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.position = Vector2(1.5, height) / node.scale
	s.scale = Vector2.ONE * width / SHADE.get_width() / node.scale
	node.add_child(s)

static func hay(sprite: Sprite2D, on_ground: bool) -> void:
	var strip := AtlasTexture.new()
	strip.atlas = SHEET
	strip.region = Rect2(0, CELL.y * HAY, CELL.x * 4.0, CELL.y)
	strip.filter_clip = true
	sprite.texture = strip
	sprite.scale = Vector2.ONE * 0.25
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if on_ground:
		shadow(sprite, 33.0, 34.0)
