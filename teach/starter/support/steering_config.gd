class_name SteeringConfig
## Every steering number in one place. They are the values the game Mimic Keep uses for its
## scarecrows, so what you see here is what the game does.

const MAX_SPEED := 45.0                # px/s; no agent is ever faster
const RADIUS := 56.0                   # px; separation acts on agents closer than this
const SEP_WEIGHT := 2.0                # separation's weight against seek (seek has weight 1)
const MAX_FORCE := 120.0               # px/s^2; the largest change of velocity per second

const WALL_Y := 530.0                  # y of the wall line that WALL agents walk down to
const VIEW := Vector2(1280, 720)       # the window, px
