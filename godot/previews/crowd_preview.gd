extends Node2D
## A9 scenario S2, the crowd (CHANGE-BRIEF.md §4.0, R3): 12 scarecrows in a 4 x 3 block 10 px apart,
## in the real main scene with spawning, the archer and gate damage off. They are placed once with
## Game.spawn_scarecrow(); from then on only the game's own code moves them (CrowdSteering decides,
## scarecrow.gd moves). This script never writes a scarecrow's position or velocity.
## test_steering_scenarios.gd reads LAYOUT below, so the test measures the layout a human watches.
## Watch: open this scene and run it (F6); the debug view (F3) arrives in Step D.

const ORIGIN := Vector2(625, -10)      # top-left scarecrow (evidence/a9-probes/proto/probe_steering_proto.gd:51-53)
const COLS := 4
const ROWS := 3
const GAP := 10.0                      # px between neighbours, in x and in y

@onready var game: Game = $Main


## The spawn points, in spawn order.
static func layout() -> PackedVector2Array:
	var out := PackedVector2Array()
	for row in ROWS:
		for col in COLS:
			out.append(ORIGIN + Vector2(col * GAP, row * GAP))
	return out


func _ready() -> void:
	game.spawning_enabled = false
	game.gate_damage_enabled = false
	game.archer.process_mode = Node.PROCESS_MODE_DISABLED
	for p in layout():
		game.spawn_scarecrow(p)
