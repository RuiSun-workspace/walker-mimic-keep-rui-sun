extends Node2D
## A9 scenario S3, wall arrival (CHANGE-BRIEF.md §4.0, R5): a row of scarecrows standing at the wall,
## and walkers dropped from above the screen onto the exact x of some of them. Real main scene with
## spawning, the archer and gate damage off. Everything is placed once with Game.spawn_scarecrow(),
## standers first, so each walker is the later spawn and the tie-break pushes it right. From then on
## only the game's own code moves them; this script never writes a scarecrow's position or velocity.
## test_steering_scenarios.gd reads the consts below, so the test measures the layout a human watches.

const STANDER_XS := [400.0, 520.0, 640.0, 760.0, 880.0]   # 120 px apart: wider than STEER_RADIUS + landing offset
const DROP_ON := [1, 2, 3]             # indices into STANDER_XS: a walker is dropped on each of these
const DROP_Y := -40.0                  # where a walker starts, as the real spawner (main.gd)

@onready var game: Game = $Main


func _ready() -> void:
	game.spawning_enabled = false
	game.gate_damage_enabled = false
	game.archer.process_mode = Node.PROCESS_MODE_DISABLED
	for x: float in STANDER_XS:
		game.spawn_scarecrow(Vector2(x, Tuning.SCARECROW_STOP_Y))
	for i: int in DROP_ON:
		game.spawn_scarecrow(Vector2(STANDER_XS[i], DROP_Y))
