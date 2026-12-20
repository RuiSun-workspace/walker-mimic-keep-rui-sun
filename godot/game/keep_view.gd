extends Node2D
## All four poses share the same feet and offer pivot. Keep the stage and menu in sync.
## Rui's playtest, 2026-12-20: Mimi stands in front of the gate, so the crack overlays (keep_gate_1 / 2) could not be
## seen; they are no longer shown. The gate's state is read from Mimi's face alone (worried below BROKEN_BELOW).
const CHEST := preload("res://art/regalia/mimi.png")
const CONTACT := preload("res://art/contact.svg")
const MIMI_REST := Vector2(640,641)
const MOUTH_AT := Vector2(640,644)
const DAMAGED_BELOW := .66
const BROKEN_BELOW := .33
const BLINK_EVERY := Vector2(2.5,4.5)
const BLINK_TIME := .13

@onready var _gate: Sprite2D = $Gate
@onready var _mimi: Sprite2D = $Mimi
var _game: Node
var _t := 0.0
var _next_blink := 3.0
var _blink_left := 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_game = get_parent()
	_rng.seed = 11
	process_mode = Node.PROCESS_MODE_ALWAYS
	_mimi.texture = CHEST
	_mimi.hframes = 2
	_mimi.vframes = 2
	_mimi.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_mimi.scale = Vector2(.25,.25)
	_mimi.position = MIMI_REST
	var shadow := Sprite2D.new()
	shadow.texture = CONTACT
	shadow.scale = Vector2(118.0 / CONTACT.get_width(),20.0/CONTACT.get_height())
	shadow.position = Vector2(640,685)
	add_child(shadow)
	move_child(shadow,_mimi.get_index())


func _offer_open() -> bool:
	return _game != null and "card_offer" in _game and not (_game.get("card_offer") as Array).is_empty()


func is_mimi_open() -> bool:
	return _mimi != null and _mimi.frame == 2


func mouth_position() -> Vector2:
	return MOUTH_AT


func _process(delta: float) -> void:
	var open := _offer_open()
	if get_tree().paused and not open:
		return
	_t += delta
	var frac := 1.0
	if _game != null and "gate_hp" in _game:
		frac = float(_game.get("gate_hp"))/Tuning.GATE_HP
	var step := 0 if frac>=DAMAGED_BELOW else (1 if frac>=BROKEN_BELOW else 2)
	_gate.visible = false                 # no crack overlay (see the note at the top)
	if open:
		_mimi.frame = 2
	else:
		_next_blink -= delta
		if _next_blink<=0.0:
			_blink_left = BLINK_TIME
			_next_blink = _rng.randf_range(BLINK_EVERY.x,BLINK_EVERY.y)
		_blink_left = maxf(_blink_left-delta,0.0)
		_mimi.frame = 3 if step==2 else (1 if _blink_left>0.0 else 0)
	var shake := sin(_t*47.0)*1.5 if step==2 and frac>0.0 else 0.0
	_mimi.position = MIMI_REST + Vector2(shake,0)
