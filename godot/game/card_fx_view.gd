extends Node2D
## Presentation only (A10 run 8, CHANGE-BRIEF.md Revision 14.3, 14.6). World/CardFx: draws what two cards
## add to the field, reading Main's card levels and signals only; writes nothing but its own drawing.
##   Repairer - a small worker on the wall walk beside the gate (x WORKER_X), drawn while the card's level
##              is above 0, swinging a hammer at a brick (faster at higher levels).
##   Storm    - a pale flash over the whole screen for FLASH_TIME s on each discharge.
## Timed in _process, so it freezes while paused and after the run ends (World disabled), like the effects.

const WORKER_X := 700.0
const WORKER_FEET_Y := 596.0
const FLASH_TIME := 0.15
const OUTLINE := Color("2b2b2b")

var _game: Game
var _t := 0.0
var flash_left := 0.0                 # s of Storm flash still showing (tests may read it)


func _ready() -> void:
	_game = owner as Game
	if _game != null:
		_game.storm_discharged.connect(func() -> void: flash_left = FLASH_TIME)


func _process(delta: float) -> void:
	_t += delta
	flash_left = maxf(flash_left - delta, 0.0)
	queue_redraw()


## Whether the Repairer worker is drawn now.
func worker_shown() -> bool:
	return _game != null and _game.card_level(&"repairer") > 0


func _draw() -> void:
	if worker_shown():
		_draw_worker(_game.card_level(&"repairer"))
	if flash_left > 0.0:
		var a := 0.35 * flash_left / FLASH_TIME
		draw_rect(Rect2(Vector2.ZERO, Tuning.VIEW), Color(0.85, 0.92, 1.0, a), true)


func _draw_worker(level: int) -> void:
	var f := Vector2(WORKER_X, WORKER_FEET_Y)
	# a brick he is fixing
	draw_rect(Rect2(f + Vector2(12, -10), Vector2(16, 10)).grow(1.5), OUTLINE, true)
	draw_rect(Rect2(f + Vector2(12, -10), Vector2(16, 10)), Color("b0644a"), true)
	# legs, body (overalls), head with a cap
	draw_line(f + Vector2(-4, 0), f + Vector2(-3, -10), OUTLINE, 3.0, true)
	draw_line(f + Vector2(4, 0), f + Vector2(3, -10), OUTLINE, 3.0, true)
	draw_rect(Rect2(f + Vector2(-7, -24), Vector2(14, 15)).grow(1.5), OUTLINE, true)
	draw_rect(Rect2(f + Vector2(-7, -24), Vector2(14, 15)), Color("4f7fc4"), true)
	draw_circle(f + Vector2(0, -30), 6.5, OUTLINE)
	draw_circle(f + Vector2(0, -30), 5.0, Color("f0c9a0"))
	draw_rect(Rect2(f + Vector2(-6, -37), Vector2(12, 4)), Color("e8c040"), true)
	# the hammer arm swings down onto the brick
	var speed := 5.0 + 2.0 * level
	var a := deg_to_rad(-80.0 + 70.0 * absf(sin(_t * speed)))
	var shoulder := f + Vector2(5, -20)
	var hand := shoulder + Vector2.from_angle(a) * 11.0
	draw_line(shoulder, hand, OUTLINE, 3.0, true)
	var head_dir := Vector2.from_angle(a)
	var hammer := hand + head_dir * 7.0
	draw_line(hand, hammer, Color("6b4a2a"), 2.5, true)
	var side := head_dir.orthogonal() * 4.0
	draw_line(hammer - side, hammer + side, OUTLINE, 5.0, true)
	draw_line(hammer - side, hammer + side, Color("9aa0a8"), 3.0, true)
