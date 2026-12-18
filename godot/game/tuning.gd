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


## A10 run 2 (CHANGE-BRIEF.md §3 item 2): the same brake zone for an enemy whose top speed is `speed`.
## Same expression, same order of operations as STEER_BRAKE_ZONE, so brake_zone(SCARECROW_SPEED) is
## exactly STEER_BRAKE_ZONE (test_enemy_steering.gd asserts ==). 20 -> 31.33, 40 -> 41.33, 130 -> 168.83 px.
static func brake_zone(speed: float) -> float:
	return STEER_EDGE_MARGIN + 2.0 * speed * speed / (2.0 * STEER_MAX_FORCE)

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

# A10 run 2 enemies (CHANGE-BRIEF.md §2.3, §2.4, O1-O4, Revisions 1 and 2). Rui expects to lower the
# damage numbers after playing (§13 T3). Every type keeps the A9 steering radius in this run (stand-in
# sprites are drawn no wider than 56 px); iron's look and radius are Rui's later decision (§13 T4).
const SHIELD_SPEED := 40.0             # px/s while the wooden shield stands; SCARECROW_SPEED once it falls
const SHIELD_BURN_TO_BREAK := 5.0      # s of accumulated shield burning that destroys it (Rui B1)
const SHIELD_GATE_DPS := 5.0           # Claude's assumption, TBD in the brief (§2.4)
const SHIELD_RADIUS := 56.0
const IRON_HP := 120.0
const IRON_SPEED := 20.0               # Rui B2 (changed from the suggested 30)
const IRON_GATE_DPS := 10.0
const IRON_PHYSICAL_FACTOR := 0.2      # 10 -> 2 physical, reaction 15 -> 3 (O2, Revision 1.1)
const IRON_CONDUCTION := 20.0          # added by a lightning hit, not reduced by the armour
const IRON_RADIUS := 56.0
const SLIME_HP := 50.0
const SLIME_SPEED := 130.0
const SLIME_GATE_DPS := 8.0            # 0 while frozen (Revision 2.3)
const SLIME_CONDUCTION := 10.0
const SLIME_RADIUS := 56.0
const FREEZE_DURATION := 3.0           # s; an ice hit on a frozen slime does not refresh it (Revision 2.2)
const FREEZE_IMMUNITY := 2.0           # s after a thaw during which ice chills instead (O4)

const GATE_HP := 100.0                # GDD 6.2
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

# A10 run 4 modes (CHANGE-BRIEF.md §2.5, §5, Revision 4). Both encounters last SURVIVE_TIME (90 s).
# Encounter 1 "the fast enemy" (Revision 4.1, Rui's Q1; spacing changed after Rui's playtests: every 3 s
# was too many (Revision 5: 6 s), every 6 s too few (Revision 9)): a scarecrow every 5 s from 1 s
# (1, 6, ..., 86: 18 in all, no scarecrow packs), plus a slime pack (the PACK_SIZE/PACK_GAP shape) at
# 10, 30, 50, 70 s.
const ENCOUNTER_1_SEED := 1
const ENC1_SCARECROW_FIRST := 1.0
const ENC1_SCARECROW_EVERY := 5.0
const ENC1_SLIME_PACK_TIMES: Array[float] = [10.0, 30.0, 50.0, 70.0]
# Encounter 2 "who first" (Revision 4.2): the group shield, iron, shield at 1, 26, 51, 76 s in a fixed
# formation (iron at a random x in [460, 820], the shields 400 px either side), one slime pack at 45 s,
# no plain scarecrows. "At the start" = 1 s and "the middle" = 45 s (Revision 4.5, Q2).
const ENCOUNTER_2_SEED := 2
const ENC2_GROUP_TIMES: Array[float] = [1.0, 26.0, 51.0, 76.0]
const ENC2_SLIME_PACK_TIME := 45.0
const ENC2_IRON_X_MIN := 460.0
const ENC2_IRON_X_MAX := 820.0
const ENC2_SHIELD_OFFSET := 400.0
# Endless (Revision 4.4): every number below is CLAUDE'S PROPOSAL, kept by Rui "for now" and tuned with
# §13 T3 after Rui plays it. Interval max(0.6, 3.0 - t/90) s (3.0 at 0 s, 2.0 at 90 s, 0.6 from 216 s);
# each event draws one unlocked type by weight; a slime event is a pack (next event after PACK_TIMER_SCALE
# intervals). Ends only when the gate falls.
const ENDLESS_INTERVAL_START := 3.0    # Claude's proposal
const ENDLESS_INTERVAL_DROP := 90.0    # s for the interval to drop by 1 s; Claude's proposal
const ENDLESS_INTERVAL_MIN := 0.6      # Claude's proposal
const ENDLESS_TYPES: Array[StringName] = [&"scarecrow", &"shield", &"iron", &"slime"]   # draw order
const ENDLESS_UNLOCK := {&"scarecrow": 0.0, &"shield": 20.0, &"iron": 45.0, &"slime": 70.0}  # s; Claude's proposal
const ENDLESS_WEIGHT := {&"scarecrow": 4.0, &"shield": 2.0, &"iron": 1.0, &"slime": 1.0}     # Claude's proposal


# A10 run 6 level-up cards (CHANGE-BRIEF.md §2.6, Revision 7.3). EVERY NUMBER AND CARD BELOW IS A STAND-IN
# until Rui designs the thresholds and the pool (§13 T1, T2). Endless only, and only in a run the title
# started. The draw takes the first CARD_OFFER_SIZE cards still available, in this order (no rng, so the
# Endless spawn sequence is untouched); "requires" names the card that unlocks a second-tier card.
const CARD_STANDIN_EVERY := 10         # stand-in (T1): an offer every 10 kills
const CARD_OFFER_SIZE := 3             # §2.6: three cards, choose one
const CARD_INPUT_GUARD := 0.5          # s; input on a newly opened card screen is ignored (Revision 7.3)
const CARD_STANDIN_MEND := 20.0        # stand-in: gate HP restored, capped at GATE_HP
const CARD_STANDIN_MEND_2 := 40.0      # stand-in, tier 2 after Mend
const CARD_STANDIN_BREATHER := 5.0     # stand-in: s added to the next spawn's wait
const CARD_STANDIN_THICK_GATE := 0.75  # stand-in: gate damage factor (25 % less)
const CARD_STANDIN_POOL := {
	&"mend": {"name": "Mend (stand-in)", "text": "Gate +20 HP", "requires": &""},
	&"breather": {"name": "Breather (stand-in)", "text": "The next enemy comes 5 s later", "requires": &""},
	&"thick_gate": {"name": "Thick gate (stand-in)", "text": "The gate takes 25 % less damage", "requires": &""},
	&"mend_2": {"name": "Mend II (stand-in)", "text": "Gate +40 HP", "requires": &"mend"},
}


## A10 run 4: the Endless spawn interval at elapsed time t (Revision 4.4, Claude's proposal).
static func endless_interval(t: float) -> float:
	return maxf(ENDLESS_INTERVAL_MIN, ENDLESS_INTERVAL_START - t / ENDLESS_INTERVAL_DROP)
