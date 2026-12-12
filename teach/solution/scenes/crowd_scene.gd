extends Scenario
## Exercise 2, the crowd: twelve agents in a 4 x 3 block, 10 px apart, with no target. Only
## separation moves them. The main scene of the project.

const ORIGIN := Vector2(625, 350)      # top-left agent; the block is centred on (640, 360)
const COLS := 4
const ROWS := 3
const GAP := 10.0                      # px between neighbours, in x and in y


## The spawn points, in spawn order (row by row).
static func layout() -> PackedVector2Array:
	var out := PackedVector2Array()
	for row in ROWS:
		for col in COLS:
			out.append(ORIGIN + Vector2(col * GAP, row * GAP))
	return out


func _place() -> void:
	for p in layout():
		spawn(p)
