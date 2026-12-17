class_name Tuning
## Every gameplay number in one place.
## "GDD" = Mimic Keep GDD v0.1 (Assignment 4); "proto" = chosen for this prototype, to be playtested.

const VIEW := Vector2(1280, 720)
const WALL_TOP := 600.0                # y of the wall walk the archer stands on

const ARCHER_SPEED := 420.0            # px/s, GDD 5.1
const ARCHER_MARGIN := 40.0            # px kept between the archer and the screen edge
const FIRE_INTERVAL := 0.6             # s between auto-fired arrows, proto
const FIRE_CONE_DEG := 120.0           # main weapon targets inside this upward cone, GDD 6.2

const ARROW_SPEED := 900.0             # px/s, proto
const ARROW_DAMAGE := 10.0             # proto
const ARROW_HIT_RADIUS := 26.0         # px from the scarecrow's centre, proto

const SCARECROW_HP := 40.0             # proto
const SCARECROW_SPEED := 45.0          # px/s down the screen, proto
const SCARECROW_GATE_DPS := 5.0        # gate damage per scarecrow at the wall, proto
# Was WALL_TOP - 30 (570): level with the archer (y 572), so a scarecrow at the wall sat ~90 deg off
# the fire cone and was only targeted within 3 px (Rui's playtest 2026-10-29). 500 fixed the aim but
# looked too far from the wall; Rui chose 530 from 500/520/530/540: feet 30 px above the walkway, in
# the cone within +-73 px of the archer.
const SCARECROW_STOP_Y := WALL_TOP - 70.0

# A9 steering (CHANGE-BRIEF.md §4.0, hybrid separation; values from evidence/a9-probes/summary.md §4).
# The speed cap is SCARECROW_SPEED.
const STEER_RADIUS := 56.0             # px; separation acts on scarecrows closer than this (sprite width)
const STEER_SEP_WEIGHT := 2.0          # separation's weight against seek (weight 1)
const STEER_MAX_FORCE := 120.0         # px/s^2; the largest change of velocity per second
const STEER_EDGE_MARGIN := 28.0        # px; steering never pushes x beyond [28, VIEW.x - 28]
# CHANGE-BRIEF.md Revision 1 (2026-12-12): inside this distance from an edge, the desired velocity's
# outward x is clipped to 0 before steer(), so the force limit does the braking. Margin plus twice the
# purely sideways stopping distance SPEED^2 / (2 x MAX_FORCE) = 8.4375 px (doubled because x and y
# share the force limit): 28 + 16.875 = 44.875 px.
const STEER_BRAKE_ZONE := STEER_EDGE_MARGIN + 2.0 * SCARECROW_SPEED * SCARECROW_SPEED / (2.0 * STEER_MAX_FORCE)

const BURN_DURATION := 4.0             # s, GDD 6.3 "Burning: 4 dmg/s for 4 s"
const BURN_DPS := 4.0                  # GDD 6.3

# A10 elements (CHANGE-BRIEF.md §2.1-§2.3, Revision 1). Every arrow deals ARROW_DAMAGE physical damage.
const ELEMENTS: Array[StringName] = [&"fire", &"lightning", &"ice"]   # Space cycles in this order; runs start on [0]
const CHILL_DURATION := 3.0            # s, Rui A4; an ice re-hit refreshes it, no stacking
const CHILL_SPEED_FACTOR := 0.5        # Chilled multiplies the max speed (Rui A4, Revision 1.3: via the force limit)
const FIRE_ON_CHILL_DAMAGE := 15.0     # reaction damage of a fire hit on a chilled enemy (Revision 1.1, was 25)
# Display only (HUD label, non-fire arrow tint); the fire arrow keeps its sprite untinted. Proto, Rui to judge.
const ELEMENT_COLORS := {
	&"fire": Color(1.0, 0.55, 0.15),
	&"lightning": Color(1.0, 0.92, 0.25),
	&"ice": Color(0.45, 0.8, 1.0),
}

const GATE_HP := 100.0                 # GDD 6.2
const SURVIVE_TIME := 90.0             # s to win the prototype's single wave, proto
# Rui's playtest 2026-10-25 at 2.4 -> 0.9: "目前的怪物数量太多了，很难通关". tools/balance_sim.gd agreed
# (the chasing bot lost 8/8 seeds at ~75 s); at 3.0 -> 1.5 it won 8/8 and standing still lost 7/8.
const SPAWN_INTERVAL_START := 3.0      # s between scarecrows at the start, proto
const SPAWN_INTERVAL_END := 1.5        # s between scarecrows at SURVIVE_TIME, proto

# A9 pack spawns (CHANGE-BRIEF.md §4.0, R9; Rui's choice, evidence/a9-probes/summary.md §5).
const PACK_START := 30.0               # s; packs only from this elapsed time on
const PACK_EVERY := 3                  # every Nth spawn event, counted from the start of the run, is a pack
const PACK_SIZE := 3                   # scarecrows in a pack
const PACK_GAP := 20.0                 # px between pack members at spawn
const PACK_TIMER_SCALE := 3.0          # the next spawn waits this many normal intervals after a pack
