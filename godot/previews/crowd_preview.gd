extends Node2D
## A9 scenario S2, the crowd (CHANGE-BRIEF.md §4.0, R3): 12 scarecrows in a 4 x 3 block 10 px apart,
## in the real main scene with spawning, the archer and gate damage off. They are placed once with
## Game.spawn_scarecrow(); from then on only the game's own code moves them (CrowdSteering decides,
## scarecrow.gd moves). This script never writes a scarecrow's position or velocity.
## test_steering_scenarios.gd reads LAYOUT below, so the test measures the layout a human watches.
## Watch: open this scene and run it (F6); the debug view (F3) arrives in Step D.
##
## CHANGE-BRIEF.md Revision 2: the block is exactly mirror-symmetric about x 640, and an exactly
## mirrored middle pair slides together into the gap between two standers just before landing
## (evidence/a9-probes/summary.md §7). So S2 moves each spawn x by a small seeded jitter; the exact
## mirror layout stays available (`mirror`) as the named known-limit case S2-mirror.

const ORIGIN := Vector2(625, -10)      # top-left scarecrow (evidence/a9-probes/proto/probe_steering_proto.gd:51-53)
const COLS := 4
const ROWS := 3
const GAP := 10.0                      # px between neighbours, in x and in y
const JITTER_SEED := 1                 # Revision 2: the one fixed seed of the spawn-x jitter
const JITTER := 0.5                    # px; each spawn x moves by randf_range(-JITTER, JITTER)

## true = the exact mirror-symmetric block (S2-mirror, the known limit). Set before the preview enters
## the tree; the preview opens on the jittered layout.
@export var mirror := false

@onready var game: Game = $Main


## The spawn points, in spawn order: the 4 x 3 block, each x jittered by one RandomNumberGenerator
## seeded with JITTER_SEED (drawn in spawn order), or exactly the block when `exact_mirror` is true.
static func layout(exact_mirror := false) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = JITTER_SEED
	var out := PackedVector2Array()
	for row in ROWS:
		for col in COLS:
			var p := ORIGIN + Vector2(col * GAP, row * GAP)
			if not exact_mirror:
				p.x += rng.randf_range(-JITTER, JITTER)
			out.append(p)
	return out


func _ready() -> void:
	game.spawning_enabled = false
	game.gate_damage_enabled = false
	game.archer.process_mode = Node.PROCESS_MODE_DISABLED
	for p in layout(mirror):
		game.spawn_scarecrow(p)
