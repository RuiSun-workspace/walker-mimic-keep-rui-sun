extends Node2D
## Presentation only (CHANGE-BRIEF.md Revision 12): the castle wall, the gate and Mimi, rendered in Blender
## by tools/blender/build_keep_art.py (assets/sprites/keep/). Reads the run's gate_hp; writes only its own
## sprites. The gate shows damage at two steps of gate HP; Mimi blinks now and then and trembles while the
## gate is low. Nothing here changes a rule, a timer or a test-visible value.

const GATE_TEX := [null, preload("res://assets/sprites/keep/keep_gate_1.png"),
	preload("res://assets/sprites/keep/keep_gate_2.png")]
const MIMI_OPEN := preload("res://assets/sprites/keep/mimi_keep_0.png")
const MIMI_BLINK := preload("res://assets/sprites/keep/mimi_keep_1.png")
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


func _process(delta: float) -> void:
	_t += delta
	var frac := 1.0
	if _game != null and "gate_hp" in _game:
		frac = float(_game.get("gate_hp")) / Tuning.GATE_HP
	var step := 0 if frac >= DAMAGED_BELOW else (1 if frac >= BROKEN_BELOW else 2)
	_gate.visible = step > 0
	if step > 0 and _gate.texture != GATE_TEX[step]:
		_gate.texture = GATE_TEX[step]
	_next_blink -= delta
	if _next_blink <= 0.0:
		_blink_left = BLINK_TIME
		_next_blink = _rng.randf_range(BLINK_EVERY.x, BLINK_EVERY.y)
	_blink_left = maxf(_blink_left - delta, 0.0)
	_mimi.texture = MIMI_BLINK if _blink_left > 0.0 else MIMI_OPEN
	var shake := Vector2.ZERO
	if step == 2 and frac > 0.0:
		shake = Vector2(sin(_t * 47.0) * 1.5, 0.0)
	_mimi.position = MIMI_REST + shake
