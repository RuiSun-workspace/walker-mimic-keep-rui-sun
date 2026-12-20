extends Node2D
## The gate receives continuous damage. Each real attack tick advances a visual cycle only.
## No attack cooldown, damage event, gameplay timer or hitbox is created here.
const FX := preload("res://art/siege/impact.gd")
const SHEET := preload("res://art/siege/siege.png")
const ART := preload("res://art/field_art.gd")
var pose := 0
var cycle := 0.0
var period := .85
var _row := 2
var _source: Sprite2D
var _actor: Scarecrow
var _offset := 0
var _swing := 0


func setup(s: Sprite2D, e: Scarecrow) -> void:
	_actor = e
	_source = s
	_offset = maxi(0,e.spawn_index)
	name = "SiegeMotion"
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	match e.enemy_type():
		&"iron":
			_row = ART.IRON
			period = 1.03
		&"slime":
			_row = ART.SLIME
			period = .68
		_:
			period = .94 if e.is_shield_standing() else .82
			material = s.material
	period += ((_offset * 37) % 9) * .009
	e.add_child(self)
	e.move_child(self, s.get_index()+1)
	_source.self_modulate.a = 0
	cycle = .16 + float((_offset*17)%13) * .013
	var body := e.get_node_or_null("Body") as Node2D
	if body != null:
		body.queue_redraw()


func tick(dt: float) -> void:
	cycle += dt / period
	if cycle >= 1.0:
		cycle = fmod(cycle,1.0)
		_swing += 1
	pose = 0 if cycle < .24 else (1 if cycle < .54 else (2 if cycle < .70 else 3))
	queue_redraw()


func shield_shift() -> Vector2:
	var t := cycle
	var y := -6.0*smoothstep(.12,.42,t) + 18.0*smoothstep(.44,.55,t) - 12.0*smoothstep(.65,.95,t)
	return Vector2(-3.0*sin(TAU*t), y)


func _process(_dt: float) -> void:
	# A frozen actor stays in its last pose. Do not leave a contact flash on the screen.
	if not _actor.at_wall:
		_source.self_modulate.a = 1.0
		visible = false
		return
	visible = true
	_source.self_modulate.a = 0.0
	if _actor.is_frozen():
		queue_redraw()


func _draw() -> void:
	var u := cycle
	var shield := _actor.is_shield_standing()
	var wet := _row == ART.SLIME
	var travel := smoothstep(.43,.56,u) - smoothstep(.65,.92,u)
	var wind := smoothstep(.13,.33,u) - smoothstep(.43,.55,u)
	var y := (3.0 if wet else 2.0)*travel - (4.0 if wet else 1.5)*wind
	var sign_x := -1.0 if _row == ART.IRON and _swing%2 else 1.0
	var origin := Vector2(0,y)
	var down := Rect2(-32,-40,64,80)
	if sign_x < 0.0:
		down.size.x *= -1.0
	draw_texture_rect_region(SHEET, Rect2(down.position+origin, down.size), Rect2(ART.CELL * Vector2(pose,_row), ART.CELL))
	if _actor.is_frozen():
		return
	if u > .43 and u < .63 and not wet:
		var f := sin(PI*(u-.43)/.2)
		for side in [-1,1]:
			if _row == ART.IRON and side*sign_x < 0:
				continue
			var start := Vector2(28*side, 1+13*travel)
			draw_line(start, start+Vector2(-3*side,16*f), Color(1,.94,.78,.80*f),2.0,true)
	var v := (u-.54) / .36
	if shield:
		FX.strike(self, Vector2(1,39), v, 1.1, false, _offset)
	elif _row == ART.IRON:
		FX.strike(self, Vector2(21*sign_x,39), v, 1.14, false, _offset)
	elif wet:
		FX.strike(self, Vector2(0,34), v, 1.06, true, _offset)
	else:
		FX.strike(self, Vector2(0,34), v, .95, false, _offset)
