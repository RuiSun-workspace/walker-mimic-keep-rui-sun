extends Node2D
## Presentation only (CHANGE-BRIEF.md Revision 12): the castle wall, the gate and Mimi, rendered in Blender
## by tools/blender/build_keep_art.py (assets/sprites/keep/). Reads the run's gate_hp; writes only its own
## sprites. The gate shows damage at two steps of gate HP; Mimi blinks now and then and trembles while the
## gate is low. Nothing here changes a rule, a timer or a test-visible value.
## A10 run 8b (Revision 15.2, 15.4): while Main has a card offer open, Mimi shows its open lid
## (mimi_keep_open.png, offset 18 px up so its base stays put) and does not blink, but still trembles at low
## gate HP; when the offer closes (a card taken, a restart, a quit) Mimi closes. This node processes while
## the tree is paused (the card offer pauses it), but outside an offer a paused tree freezes Mimi as before.
## Reads game.card_offer only.

const GATE_TEX := [null, preload("res://assets/sprites/keep/keep_gate_1.png"),
	preload("res://assets/sprites/keep/keep_gate_2.png")]
const MIMI_OPEN := preload("res://assets/sprites/keep/mimi_keep_0.png")
const MIMI_BLINK := preload("res://assets/sprites/keep/mimi_keep_1.png")
const MIMI_MOUTH := preload("res://assets/sprites/keep/mimi_keep_open.png")   # run 8b: lid open, spitting cards
const MOUTH_OFFSET := Vector2(0, -18)    # Revision 15.2: the open render is taller; its base stays put
const MOUTH_AT := Vector2(640, 690)      # where the cards leave Mimi's mouth (screen px), read by RunMenus
const DAMAGED_BELOW := 0.66        # gate_hp fraction: below this the doors show cracks
const BROKEN_BELOW := 0.33         # below this, broken planks and a split bar; Mimi trembles
const BLINK_EVERY := Vector2(2.5, 4.5)
const BLINK_TIME := 0.13
const MIMI_REST := Vector2(640, 710)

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
	process_mode = Node.PROCESS_MODE_ALWAYS      # run 8b: Mimi opens while the card offer has paused the tree


## Whether Main has a card offer open now (read-only).
func _offer_open() -> bool:
	return _game != null and "card_offer" in _game and not (_game.get("card_offer") as Array).is_empty()


## Run 8b, read-only for tests and RunMenus: Mimi is showing its open lid.
func is_mimi_open() -> bool:
	return _mimi != null and _mimi.texture == MIMI_MOUTH


## Run 8b: the screen point the cards fly out of.
func mouth_position() -> Vector2:
	return MOUTH_AT


func _process(delta: float) -> void:
	var open := _offer_open()
	if get_tree().paused and not open:
		return                                   # the pause menu freezes Mimi exactly as before run 8b
	_t += delta
	var frac := 1.0
	if _game != null and "gate_hp" in _game:
		frac = float(_game.get("gate_hp")) / Tuning.GATE_HP
	var step := 0 if frac >= DAMAGED_BELOW else (1 if frac >= BROKEN_BELOW else 2)
	_gate.visible = step > 0
	if step > 0 and _gate.texture != GATE_TEX[step]:
		_gate.texture = GATE_TEX[step]
	if open:
		_mimi.texture = MIMI_MOUTH               # no blink while the cards are offered (Revision 15.4)
		_mimi.offset = MOUTH_OFFSET
	else:
		_next_blink -= delta
		if _next_blink <= 0.0:
			_blink_left = BLINK_TIME
			_next_blink = _rng.randf_range(BLINK_EVERY.x, BLINK_EVERY.y)
		_blink_left = maxf(_blink_left - delta, 0.0)
		_mimi.texture = MIMI_BLINK if _blink_left > 0.0 else MIMI_OPEN
		_mimi.offset = Vector2.ZERO
	var shake := Vector2.ZERO
	if step == 2 and frac > 0.0:
		shake = Vector2(sin(_t * 47.0) * 1.5, 0.0)
	_mimi.position = MIMI_REST + shake
