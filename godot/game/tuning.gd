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
# Revision 15.1 (replaces SHIELD_BURN_TO_BREAK, Rui B1's 5 s of accumulated burning): the standing shield has
# durability; every arrow that hits it chips CHIP_FACTOR x its physical damage (5, or 6/7/8 with Sharp Arrows),
# and burning removes BURN_DPS per second, so burning alone still breaks it in 40 / 8 = 5 s.
const SHIELD_DURABILITY := 40.0
const SHIELD_CHIP_FACTOR := 0.5
const SHIELD_BURN_DPS := 8.0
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
# Revision 21 (Rui, after the Endless review): the group's iron appears in the field at y ENC2_IRON_Y, ENC2_IRON_WARN s
# after the shields, with a warning marker at its spot meanwhile (World/CardFx), so walking under a shield the whole
# time lets the iron reach the wall.
const ENC2_IRON_Y := 290.0
const ENC2_IRON_WARN := 1.5
# Endless (Revision 4.4): every number below is CLAUDE'S PROPOSAL, kept by Rui "for now" and tuned with
# §13 T3 after Rui plays it. Interval max(0.6, 3.0 - t/90) s (3.0 at 0 s, 2.0 at 90 s, 0.6 from 216 s);
# each event draws one unlocked type by weight; a slime event is a pack (next event after PACK_TIMER_SCALE
# intervals). Ends only when the gate falls.
const ENDLESS_INTERVAL_START := 4.0    # Claude's proposal
const ENDLESS_INTERVAL_DROP := 120.0    # s for the interval to drop by 1 s; Claude's proposal
const ENDLESS_INTERVAL_MIN := 0.45      # Claude's proposal
# Revision 17.3 (replaces Revision 16.4's HP growth): each Endless spawn event brings endless_spawn_count(t)
# enemies: 1 before COUNT_START s, then one more every COUNT_STEP s (first numbers, Claude).
const ENDLESS_COUNT_START := 270.0     # Revision 19.10 (was 330, Revision 18)
const ENDLESS_COUNT_STEP := 120.0
const ENDLESS_TYPES: Array[StringName] = [&"scarecrow", &"shield", &"iron", &"slime"]   # draw order
const ENDLESS_UNLOCK := {&"scarecrow": 0.0, &"shield": 30.0, &"iron": 90.0, &"slime": 110.0}  # s; Claude's proposal
const ENDLESS_WEIGHT := {&"scarecrow": 4.0, &"shield": 2.0, &"iron": 1.0, &"slime": 1.0}     # Claude's proposal


# A10 run 8 level-up cards (CHANGE-BRIEF.md §2.6, Revision 13.1 thresholds, Revision 14 pool and levels;
# they replace the run-6 stand-ins of Revision 7.3). Endless only, and only in a run the title started.
# Numbers are the first build's (Revision 14.3, 14.5); Rui tunes them after playing.
const CARD_THRESHOLDS: Array[int] = [5, 12, 20, 30, 42]   # Revision 13.1; then each gap CARD_GAP_STEP more
const CARD_GAP_STEP := 2
## Revision 23: the 6th threshold (index 5) is 50 (was 56); the rule above is unchanged, so 72, 90, ... follow.
## Revision 26 (Codex for Rui): the 5th threshold (index 4) is 40 (was 42). It is an override, so the gap rule still
## runs from CARD_THRESHOLDS' 42 and every later value (72, 90, 110, 132 ...) is unchanged.
const CARD_THRESHOLD_OVERRIDES := {4: 40, 5: 50}
const CARD_OFFER_SIZE := 3             # §2.6: three cards, choose one
const CARD_INPUT_GUARD := 0.5          # s; input on a newly opened card screen is ignored (Revision 7.3)
const CARD_FLY_TIME := 0.6             # s; the cards fly out of Mimi's mouth to their row; the guard starts after (Revision 15.2)
const CARD_FLY_START_SCALE := 0.15     # presentation: the cards' size as they leave the mouth (Revision 15.2, "growing from small")
const HV_SHOCK := 8.0                  # High Voltage's shock on scarecrows at factor 1 (Revision 14.3, 14.6)
const WILDFIRE_CHECK := 0.5            # s between Wildfire's spread checks (Revision 23; was 1.0, Revision 14.3)
const HOMING_TURN_DEG := 270.0         # deg/s, Homing's largest turn (Revision 14.6)
## Revision 27 (Codex for Rui): an unmarked fan with Homing spreads: each side arrow seeks its own enemy within this many
## degrees of its initial direction, turning at most HOMING_SIDE_TURN_DEG deg/s (the centre arrow keeps HOMING_TURN_DEG).
const HOMING_SIDE_CONE_DEG := 25.0
const HOMING_SIDE_TURN_DEG := 150.0
const MULTISHOT_GAP := 12.0            # px between Multishot Lv 1's two parallel arrows (Revision 14.6)
const MULTISHOT_FAN_DEG := 8.0         # deg between neighbouring arrows of a fan (Revision 14.6)
const OVERLOAD_IRON_FACTOR := 0.5      # iron takes 50 % of the Overload burst (Revision 14.7)
const FROZEN_BRITTLE_SCALE := 2.0      # a frozen enemy takes this many times Brittle's bonus (Revision 17.2)
const FROST_NOVA_FX_TIME := 0.3        # s; presentation: Frost Nova's pale ring expands for this long (Revision 17.8)
## Revision 19.5: Frost Lv 3 freezes an ordinary enemy (not a slime, not a boss) that is already chilled for this
## long, then it is immune to that freeze for FROST_FREEZE_IMMUNITY s (ice only chills it then).
const FROST_FREEZE_DURATION := 1.5
const FROST_FREEZE_IMMUNITY := 3.0
## Revision 19.7: each Chain Lightning jump deals this share of the jump before it (jump k: conduction x 0.7^k).
const CHAIN_DECAY := 0.7
## Revision 17.1: a left click marks the nearest enemy whose centre is within this many px of the click.
const MARK_PICK_RADIUS := 28.0
## One table: id -> name, maximum level, requirement {card: level}, the value per level ("values", and
## "range" where a level has two numbers) and the card's one line per level. Pool order = this order.
## Revision 19 (2026-12-19): Pierce 1/2/3, Quick Shot 0.50/0.43/0.37, Blaze = burn damage per second 6/8/10
## (duration stays 4 s), Frost 4/5/5 s and Lv 3 freezes chilled ordinary enemies, High Voltage factors 1/1.5/2
## (shock 8/12/16), Chain Lightning 2/3/4 jumps within 160/200/240 px at CHAIN_DECAY per jump; Brittle and
## Frost Nova texts corrected to their Revision 18 values (19.8).
const CARDS := {
	# Revision 26: each enemy passed through takes PIERCE_FALLOFF of the arrow's physical damage (90 / 80 / 70 %); the +6 is gone.
	&"pierce": {"name": "Pierce", "max": 3, "requires": {}, "values": [1, 2, 3],
		"text": ["Arrows pass through 1 enemy at 90 %", "Arrows pass through 2 enemies at 90 / 80 %", "Arrows pass through 3 enemies at 90 / 80 / 70 %"]},
	# Revision 26: after Mimi's Blessing (a boss kill), only one arrow of each release gets the Blessing; the others deal
	# half their physical damage and half their conduction or shock.
	&"multishot": {"name": "Multishot", "max": 3, "requires": {}, "values": [2, 3, 5],
		"text": ["2 arrows side by side; after a boss kill the extra arrows deal half", "3 arrows in a fan; after a boss kill the extra arrows deal half", "5 arrows in a fan; after a boss kill the extra arrows deal half"]},
	# Revision 24 (Rui): offered only once Multishot is at level 2 (three arrows).
	&"homing": {"name": "Homing", "max": 1, "requires": {&"multishot": 2}, "values": [1],
		# Revision 27: without a mark, a fan's side arrows each seek a different enemy.
		"text": ["Arrows home in; without a mark, side arrows each seek a different enemy"]},
	&"quick_shot": {"name": "Quick Shot", "max": 3, "requires": {}, "values": [0.50, 0.43, 0.37],
		"text": ["An arrow every 0.50 s", "An arrow every 0.43 s", "An arrow every 0.37 s"]},
	&"sharp_arrows": {"name": "Sharp Arrows", "max": 3, "requires": {}, "values": [14.0, 18.0, 24.0],
		"text": ["Arrows deal 14", "Arrows deal 18", "Arrows deal 24"]},
	# Revision 22 (Rui): Blaze also raises the first-ignition damage (IGNITE_DAMAGE 6 without the card).
	# Revision 24 (Rui, 07): on a plain straw scarecrow the ignition is 14 / 24 / 26 ("ignite_straw"); every other
	# enemy, bosses included, keeps 14 / 16 / 18 ("ignite").
	&"blaze": {"name": "Blaze", "max": 3, "requires": {}, "values": [6.0, 8.0, 10.0], "ignite": [14.0, 16.0, 18.0],
		"ignite_straw": [14.0, 24.0, 26.0],
		# Revision 29 (Codex for Rui): at Blessing 3 a release's Blessing pulse adds BLAZE_PULSE (15 / 30 / 45), any element.
		"text": ["Burning deals 6 per second for 4 s; igniting deals 14; after 3 boss kills, a release's first hit deals +15 within 3.25 m",
			"Burning deals 8 per second for 4 s; igniting deals 16 (24 on straw); after 3 boss kills, a release's first hit deals +30 within 3.25 m",
			"Burning deals 10 per second for 4 s; igniting deals 18 (26 on straw); after 3 boss kills, a release's first hit deals +45 within 3.25 m"]},
	# Revision 23: 130 / 170 / 210 px (was 100 / 140 / 180), spread checks every 0.5 s (was 1 s).
	&"wildfire": {"name": "Wildfire", "max": 3, "requires": {}, "values": [130.0, 170.0, 210.0],
		# Revision 26: after a boss kill, the first fire hit of each release also scorches others within 3.25 m (every level)
		# for WILDFIRE_PULSE (13 / 26 / 39).
		# Revision 28: 19 / 38 / 57 after 2 boss kills.
		"text": ["Burning scarecrows light others within 3.25 m; after a boss kill, a release's first fire hit scorches others within 3.25 m for 13 (19 after 2 boss kills)",
			"Burning scarecrows light others within 4.25 m; after a boss kill, a release's first fire hit scorches others within 3.25 m for 26 (38 after 2 boss kills)",
			"Burning scarecrows light others within 5.25 m; after a boss kill, a release's first fire hit scorches others within 3.25 m for 39 (57 after 2 boss kills)"]},
	&"frost": {"name": "Frost", "max": 3, "requires": {}, "values": [4.0, 5.0, 5.0],
		"text": ["Chill and freeze last 4 s", "Chill and freeze last 5 s", "Chill and freeze last 5 s; ice freezes chilled enemies 1.5 s"]},
	# Revision 17.2 (first numbers): Brittle = extra damage share a chilled enemy takes (x2 when frozen);
	# Frost Nova = the radius (px) an ice hit chills (and freezes slimes) around the struck enemy.
	&"brittle": {"name": "Brittle", "max": 3, "requires": {}, "values": [0.4, 0.7, 1.0],
		"text": ["Chilled enemies take 40 % more damage", "Chilled enemies take 70 % more damage; frozen ones shatter (10 within 2.5 m)", "Chilled enemies take 100 % more damage; frozen ones shatter (10 within 2.5 m)"]},
	# Revision 23: 110 / 150 / 190 px (was 90 / 130 / 170).
	&"frost_nova": {"name": "Frost Nova", "max": 3, "requires": {}, "values": [110.0, 150.0, 190.0],
		# Revision 28: the Blessing pulse of an ice release adds FROST_NOVA_PULSE (6 / 12 / 18) within 3.25 m.
		"text": ["Ice hits chill enemies within 2.75 m; after a boss kill, a release's first ice hit deals 6 within 3.25 m",
			"Ice hits chill enemies within 3.75 m; after a boss kill, a release's first ice hit deals 12 within 3.25 m",
			"Ice hits chill enemies within 4.75 m; after a boss kill, a release's first ice hit deals 18 within 3.25 m"]},
	&"high_voltage": {"name": "High Voltage", "max": 3, "requires": {}, "values": [1.0, 1.5, 2.0],
		"text": ["Lightning shocks scarecrows for 8", "Shock 12, conduction x1.5", "Shock 16, conduction x2"]},
	&"chain_lightning": {"name": "Chain Lightning", "max": 3, "requires": {}, "values": [2, 3, 4],
		"range": [160.0, 200.0, 240.0],
		"text": ["Conduction jumps twice, 4 m, 70 % each", "Conduction jumps 3 times, 5 m, 70 % each", "Conduction jumps 4 times, 6 m, 70 % each"]},
	# Revision 21 (Rui, after the Endless review): available from High Voltage 2 + Chain Lightning 2 (was 3 + 3);
	# every 6 s, every STORM_FAST_PERIOD s once both are at 3.
	# Revision 28 (Codex for Rui): every 7 s (was 6), STORM_FAST_PERIOD 5.5 s (was 4).
	&"storm": {"name": "Storm", "max": 1, "requires": {&"high_voltage": 2, &"chain_lightning": 2}, "values": [7.0],
		"text": ["Every 7 s lightning strikes every enemy on screen (5.5 s with both at Lv 3)"]},
	&"melt": {"name": "Melt", "max": 3, "requires": {}, "values": [30.0, 45.0, 60.0],
		"text": ["Fire on a chilled enemy deals +30", "Fire on a chilled enemy deals +45", "Fire on a chilled enemy deals +60"]},
	&"overload": {"name": "Overload", "max": 3, "requires": {}, "values": [30.0, 45.0, 60.0],
		"range": [80.0, 110.0, 140.0],
		"text": ["Lightning on a burning enemy bursts: 30 within 2 m", "Lightning on a burning enemy bursts: 45 within 2.75 m", "Lightning on a burning enemy bursts: 60 within 3.5 m"]},
	&"repairer": {"name": "Repairer", "max": 3, "requires": {}, "values": [2.0, 3.0, 4.0],
		"text": ["A worker repairs the gate 2 HP/s", "A worker repairs the gate 3 HP/s", "A worker repairs the gate 4 HP/s"]},
	&"thick_gate": {"name": "Thick Gate", "max": 3, "requires": {}, "values": [0.8, 0.65, 0.5],
		"text": ["The gate takes 20 % less damage", "The gate takes 35 % less damage", "The gate takes 50 % less damage"]},
}


## Revision 13.1: the kill count of the i-th offer (0-based): 10, 25, 45, 70, 100, then each gap
## CARD_GAP_STEP more than the last (135, 175, 220, 270 ...).
static func card_threshold(i: int) -> int:
	if CARD_THRESHOLD_OVERRIDES.has(i):
		return CARD_THRESHOLD_OVERRIDES[i]
	var n := CARD_THRESHOLDS.size()
	if i < n:
		return CARD_THRESHOLDS[i]
	var t := CARD_THRESHOLDS[n - 1]
	var gap := CARD_THRESHOLDS[n - 1] - CARD_THRESHOLDS[n - 2]
	for k in range(n, i + 1):
		gap += CARD_GAP_STEP
		t += gap
	return t


# A10 run 8c bosses (CHANGE-BRIEF.md Revision 17.6, 17.8). Every number is a first number, tuned later with
# tools/balance_endless.gd. Endless only: one boss every BOSS_EVERY s, drawn by Main's own boss_rng, never the
# same kind twice in a row; the n-th boss has its base HP x BOSS_HP_GROWTH^(n-1).
const BOSS_EVERY := 150.0
const BOSS_KINDS: Array[StringName] = [&"straw_giant", &"iron_colossus", &"slime_mother"]
const BOSS_HP_GROWTH := 1.6
const BOSS_SCALE := 2.2                           # the body is drawn at 2.2x its minion's
const BOSS_X_MIN := 140.0
const BOSS_X_MAX := 1140.0
const BOSS_SPAWN_Y := -60.0
const BOSS_RADIUS := STEER_RADIUS * BOSS_SCALE                # 123.2 px, separation
const BOSS_HIT_RADIUS := ARROW_HIT_RADIUS * BOSS_SCALE        # 57.2 px, arrows
const BOSS_PICK_RADIUS := 28.0 * BOSS_SCALE                   # 61.6 px, the mouse mark (MARK_PICK_RADIUS x 2.2)
const BOSS_SUMMON_SIDE := 80.0          # Straw Giant: straw at x -/+ this and one at y - BOSS_SUMMON_UP
const BOSS_SUMMON_UP := 90.0
const BOSS_IRON_SIDE := 90.0            # Iron Colossus: one iron at x - this, then x + this, alternating
const GIANT_HP := 350.0
const GIANT_SPEED := 15.0
const GIANT_GATE_DPS := 20.0
const GIANT_BURN_FACTOR := 3.0          # its burning deals 3 x BURN_DPS
const GIANT_SUMMON_EVERY := 8.0
const GIANT_SUMMON_COUNT := 3
const COLOSSUS_HP := 500.0
const COLOSSUS_SPEED := 10.0
const COLOSSUS_GATE_DPS := 25.0
const COLOSSUS_PHYSICAL_FACTOR := 0.1
const COLOSSUS_CONDUCTION := 40.0
const COLOSSUS_CHILL_CONDUCTION := 2.0  # conduction x2 while chilled (after High Voltage; also Chain and Storm)
const COLOSSUS_SUMMON_EVERY := 12.0
const MOTHER_HP := 300.0
const MOTHER_SPEED := 40.0
const MOTHER_GATE_DPS := 20.0
# Revision 19.9 (ice resistance, Rui): frozen 0.8 s at every Frost level (was 0.5 x the slime's freeze: 1.5 s, or
# 2 / 2.5 / 3 s with Frost), then 5 s immune (was 4 s).
const MOTHER_FREEZE := 0.8
const MOTHER_IMMUNITY := 5.0
const MOTHER_FROZEN_DAMAGE := 2.0       # x2 from every source while frozen (multiplies Brittle's factor)
const MOTHER_CONDUCTION := 20.0
const MOTHER_SUMMON_EVERY := 12.0

# A10 run 8d boss skills (CHANGE-BRIEF.md Revision 19.9, Claude's design approved by Rui; plan Q9-Q13). Every skill
# timer (cooldown and wind-up) pauses while the boss's weakness status is on (Giant burning, Colossus chilled,
# Mother frozen); an effect already started runs to its end.
const GIANT_STOMP_EVERY := 10.0         # s between Stomp wind-ups (from when it entered)
const GIANT_STOMP_WINDUP := 0.8         # s; then every live non-boss enemy on screen is hasted
const HASTE_FACTOR := 1.5               # a hasted enemy's top speed and speed cap x this (through the force limit)
const HASTE_TIME := 3.0                 # s; a second Stomp refreshes it, never stacks
const GIANT_ENRAGE_HP := 0.5            # enraged once HP is strictly below this share of max HP (latched)
const GIANT_ENRAGE_SPEED := 2.0         # its speed x this while enraged
const COLOSSUS_BULWARK_EVERY := 12.0    # s between Bulwarks
const COLOSSUS_BULWARK_TIME := 3.0      # s up
const COLOSSUS_BULWARK_FACTOR := 0.25   # it takes this share of every source of damage while up
const COLOSSUS_CHARGE_EVERY := 15.0     # s between Charge wind-ups
const COLOSSUS_CHARGE_WINDUP := 1.0     # s of glow, then the charge
const COLOSSUS_CHARGE_DIST := 80.0      # px down, added to the walk, never past SCARECROW_STOP_Y
const COLOSSUS_CHARGE_TIME := 0.4       # s the charge takes
const MOTHER_LEAP_EVERY := 8.0          # s between Leaps
const MOTHER_LEAP_DIST := 150.0         # px sideways, away from the archer's x
const MOTHER_LEAP_TIME := 0.25          # s the leap takes
const MOTHER_LEAP_X_MIN := 140.0        # the leap keeps its x inside [140, 1140] (BOSS_X_MIN / MAX)
const MOTHER_LEAP_X_MAX := 1140.0
const MOTHER_SPLIT_HP := 0.5            # once, the first time HP falls to this share or below (not on a lethal hit)
const MOTHER_SPLIT_COUNT := 2           # slimes summoned beside her
const MOTHER_SPLIT_SIDE := 70.0         # px either side of her x, at her y

# A10 run 8d (Revision 19.10 as changed by 19.12, first numbers; tuned by Claude afterwards): in Endless every enemy
# spawned at elapsed t (bosses and summons included) has max HP x endless_hp_factor(t) = 1.25 ^ (max(0, t - 120) / 60).
const ENDLESS_HP_GROWTH_START := 120.0
const ENDLESS_HP_GROWTH_PER_MIN := 1.25


## Revision 17.6: the n-th boss's growth factor 1.6^(n-1) (n from 1). Unchanged by Revision 26.
static func boss_hp_scale(n: int) -> float:
	return pow(BOSS_HP_GROWTH, float(n - 1))


## Revision 26 (Codex for Rui): the n-th boss's ordinal multiplier, on top of its 1.6^(n-1); the 4th value holds for
## every later boss. Same-kind bosses still rise over time (test_bosses checks the schedule 150 n s).
## Revision 27 (Codex for Rui): the 4th (and every later) value is 0.60 (was 0.75).
const BOSS_ORDINAL_MULT: Array[float] = [1.0, 1.04, 0.70, 0.60]


## Revision 26: the n-th boss's whole HP multiplier before the time factor: 1.6^(n-1) x BOSS_ORDINAL_MULT[min(n, 4) - 1].
static func boss_hp_multiplier(n: int) -> float:
	return boss_hp_scale(n) * BOSS_ORDINAL_MULT[clampi(n, 1, BOSS_ORDINAL_MULT.size()) - 1]


## Revision 19.10, 19.12: the Endless HP factor of an enemy spawned at elapsed t; exactly 1.0 up to 120 s.
## Revision 26: bosses only (their time factor is unchanged); ordinary enemies and summons use endless_mob_hp_factor().
static func endless_hp_factor(t: float) -> float:
	if t <= ENDLESS_HP_GROWTH_START:
		return 1.0
	return pow(ENDLESS_HP_GROWTH_PER_MIN, (t - ENDLESS_HP_GROWTH_START) / 60.0)


## Revision 26 (Codex for Rui): the Endless HP factor of an ordinary enemy (summons included) spawned at elapsed t,
## compounding per minute: x1 to 120 s, x1.25/min to 180 s, x1.18/min to 600 s, then x1.25/min. Each segment starts
## from the value the last one reached, so the curve is continuous. Exactly 1.0 up to 120 s.
const ENDLESS_MOB_HP_SEGMENTS := [[120.0, 180.0, 1.25], [180.0, 600.0, 1.18], [600.0, INF, 1.25]]


static func endless_mob_hp_factor(t: float) -> float:
	var f := 1.0
	for seg: Array in ENDLESS_MOB_HP_SEGMENTS:
		var a: float = seg[0]
		if t <= a:
			break
		f *= pow(float(seg[2]), (minf(t, float(seg[1])) - a) / 60.0)
	return f


## Revision 17.3, 19.10: how many enemies one Endless spawn event brings at elapsed time t (1 before 270 s, 2 from
## 270 s, 3 from 390 s, ...). Each member draws its own type (a slime member is a pack of PACK_SIZE).
## Revision 21 (Rui, after the Endless review): from ENDLESS_ALT_FROM to ENDLESS_ALT_TO s (the 30 s before the second
## boss) events alternate 1 and 2 members, by the event's number n (Main.spawn_events after it is counted: odd 1, even
## 2); elsewhere exactly endless_spawn_count(t).
const ENDLESS_ALT_FROM := 270.0
const ENDLESS_ALT_TO := 300.0
const STORM_FAST_PERIOD := 5.5         # Revision 28 (was 4.0)
# Revision 22 (Rui, after playing Revision 21):
# - a fire arrow that sets an enemy's own body burning (it was not burning before the hit) deals IGNITE_DAMAGE at once
#   (Blaze: its "ignite" values); a refresh, a Wildfire spread and a standing shield catching fire deal none;
# - the first FIRST_OFFERS_WITH_OUTPUT threshold offers always hold at least one OUTPUT_CARDS card;
# - while the first boss is alive the Endless spawn interval is x FIRST_BOSS_INTERVAL_SCALE (slower);
# - iron and shield-scarecrow kills give ENEMY_XP card progress (2); every other enemy gives 1.
const IGNITE_DAMAGE := 6.0
const FIRST_OFFERS_WITH_OUTPUT := 3
const OUTPUT_CARDS: Array[StringName] = [&"pierce", &"multishot", &"quick_shot", &"sharp_arrows", &"blaze",
	&"wildfire", &"high_voltage", &"chain_lightning", &"melt", &"overload", &"brittle", &"frost_nova", &"storm"]
const FIRST_BOSS_INTERVAL_SCALE := 1.5
const ENEMY_XP := {&"iron": 2, &"shield": 2}
# Revision 23 (Rui's tuning plan): the Endless spawn interval of ordinary spawn events is multiplied by the largest
# factor that applies now (factors never stack): 2.0 in [135, 150) s, 1.5 while the first boss lives, 1.3 in
# [285, 315) s; otherwise 1. Bosses, their summons and the slime pack's own x PACK_TIMER_SCALE are untouched, and
# nothing is made up afterwards.
# Revision 24: the second from 270 s (was 285). Revision 26 added [590, 650) x1.1. Revision 27 (Codex for Rui): adds
# [420, 590) x1.12 and raises [590, 650) to x1.40 (was 1.1).
const ENDLESS_SLOW_WINDOWS := [[135.0, 150.0, 2.0], [270.0, 315.0, 1.3], [420.0, 590.0, 1.12], [590.0, 650.0, 1.40]]
## Revision 26 (Codex for Rui): after the [270, 315) window, a linear ramp from 1.3 at 315 s down to 1.0 at 345 s
## ([start, end, factor at start, factor at end]); it joins the max like the windows.
const ENDLESS_SLOW_RAMP := [315.0, 345.0, 1.3, 1.0]
## Revision 23: a boss warning is shown this many seconds before each boss.
const BOSS_WARNING := 15.0
# Revision 24 (Rui's P1 list):
# - Pierce: the second enemy an arrow hits took PIERCE_SECOND_BONUS (6) more physical damage (removed by Revision 26).
# - Brittle Lv 2+: a frozen ordinary enemy that dies shatters: SHATTER_DAMAGE to every other non-boss enemy within
#   SHATTER_RADIUS (not reduced by iron's physical factor; a standing shield takes it as a chip). An enemy killed by a
#   shatter does not shatter (no recursion); bosses neither shatter nor take it.
# - Lengths shown to the player are in metres: PX_PER_M px = 1 m (the straw scarecrow is about 80 px, 2 m, tall).
## Revision 26 (Codex for Rui; replaces Revision 24's PIERCE_SECOND_BONUS 6, which made a later target take more): the
## k-th enemy an arrow passes through takes PIERCE_FALLOFF[k - 1] of that arrow's physical damage (defences as usual).
const PIERCE_FALLOFF: Array[float] = [0.9, 0.8, 0.7]
const SHATTER_DAMAGE := 10.0
const SHATTER_RADIUS := 100.0
const SHATTER_FROM_BRITTLE := 2
const PX_PER_M := 40.0
## Revision 24: Rui's two fire items, each kept by its own switch so they can be measured apart (both on).
const IGNITE_AFTER_WILDFIRE := true   # 06: the first arrow on a body Wildfire lit still pays the ignition once
const IGNITE_STRAW_TABLE := true      # 07: plain straw takes 14 / 24 / 26

# Revision 26 (design: Codex under Rui's delegation; implementation: Claude). Mimi's Blessing, Endless only: each of the
# run's first BLESSING_MAX boss kills raises it one level (Main writes RunMods.blessing; reset() sets 0). It is not a
# card (no cards_taken, no offer). With blessing 0 nothing below applies and every arrow is the pre-Revision 26 arrow.
# From blessing 1, every release is a Volley (game/volley.gd) whose state is taken at release:
# - the first arrow of the release that touches a live enemy (the claimant) deals its normal hit plus
#   BLESSING_MAGIC[blessing - 1] + BLESSING_MS_EXTRA[Multishot level at release], flat (after defences and Brittle);
#   a standing shield blocks it (the claim is spent anyway);
# - every other arrow of that release deals VOLLEY_OTHER_SCALE of its physical damage on every hit, Pierce included
#   (10 -> 5, then 4.5 / 4 / 3.5), and that share of its conduction or shock; reactions, ignition, statuses and chains are
#   not scaled; a standing shield's chip follows the physical damage;
# - at the claimant's impact, a pulse of WILDFIRE_PULSE[Wildfire level - 1] (fire releases with Wildfire) plus
#   BLESSING_PULSE_ALL (blessing >= BLESSING_PULSE_ALL_FROM, any element) hits every other live non-boss enemy that is
#   not a standing shield within BLESSING_PULSE_RADIUS (inclusive, anywhere in the arena): x overload_factor() (iron
#   half), flat otherwise (Revision 28: no Brittle; was x Brittle); no status, no reaction, no further pulse.
const BLESSING_MAX := 3
const BLESSING_MAGIC: Array[float] = [22.0, 54.0, 96.0]       # Revision 27: the third 96 (was 92)
const BLESSING_MS_EXTRA: Array[float] = [9.0, 4.0, 0.0, 0.0]   # by Multishot level 0 / 1 / 2 / 3 (Revision 28: 9 was 8)
const VOLLEY_OTHER_SCALE := 0.5
const BLESSING_PULSE_RADIUS := 130.0                          # 3.25 m
const WILDFIRE_PULSE: Array[float] = [13.0, 26.0, 39.0]       # totals by Wildfire level (not multiplied again), Blessing 1
# Revision 28 (Codex for Rui): from Blessing 2 the Wildfire part is WILDFIRE_PULSE_B2; an ice release with Frost Nova adds
# FROST_NOVA_PULSE by its level at release; the pulse is flat (no Brittle), iron still takes half; only the claimant
# starts Chain Lightning (the other arrows of a volley keep every other effect).
const WILDFIRE_PULSE_B2: Array[float] = [19.0, 38.0, 57.0]
const FROST_NOVA_PULSE: Array[float] = [6.0, 12.0, 18.0]
# Revision 29 (Codex for Rui): at Blessing 3 only, the pulse also adds BLAZE_PULSE by the Blaze level at release, for
# every element (flat, iron half, like the rest of the pulse).
const BLAZE_PULSE: Array[float] = [15.0, 30.0, 45.0]
const BLESSING_PULSE_ALL := 25.0
const BLESSING_PULSE_ALL_FROM := 3


## A length in px written for the player, in metres ("3.25 m").
static func metres(px: float) -> String:
	var t := String.num(px / PX_PER_M, 2)
	if t.ends_with(".0"):
		t = t.left(-2)
	return "%s m" % t


static func endless_interval_scale(t: float, first_boss_alive: bool) -> float:
	var f := FIRST_BOSS_INTERVAL_SCALE if first_boss_alive else 1.0
	for w: Array in ENDLESS_SLOW_WINDOWS:
		if t >= float(w[0]) and t < float(w[1]):
			f = maxf(f, float(w[2]))
	var r: Array = ENDLESS_SLOW_RAMP
	if t >= float(r[0]) and t < float(r[1]):
		f = maxf(f, lerpf(float(r[2]), float(r[3]), (t - float(r[0])) / (float(r[1]) - float(r[0]))))
	return f


## Revision 26 (Codex for Rui): from 300 s the members per event are 2 (300-420 s), 2 + n % 2 (420-480 s), 3 (480-570 s),
## 3 + n % 2 (570-630 s), then 4 + floor((t - 630) / 120); n is Main.spawn_events after it is counted (odd n gets the
## extra member). Before 300 s it is exactly the Revision 21 rule (1 before 270 s, 1 / 2 alternating in 270-300 s).
const ENDLESS_ALT2_FROM := 420.0       # 2 + n % 2 in [420, 480)
const ENDLESS_COUNT3_FROM := 480.0     # 3 from here
const ENDLESS_ALT3_FROM := 570.0       # 3 + n % 2 in [570, 630)
const ENDLESS_COUNT4_FROM := 630.0     # 4 + floor((t - 630) / ENDLESS_COUNT_STEP) from here


static func endless_event_count(t: float, n: int) -> int:
	if t >= ENDLESS_ALT_FROM and t < ENDLESS_ALT_TO:
		return 1 if n % 2 == 1 else 2
	if t >= ENDLESS_ALT2_FROM and t < ENDLESS_COUNT3_FROM:
		return 2 + n % 2
	if t >= ENDLESS_ALT3_FROM and t < ENDLESS_COUNT4_FROM:
		return 3 + n % 2
	return endless_spawn_count(t)


## The members per event without the alternating windows (event_count adds n % 2 inside them): 1 before 270 s,
## 2 to 480 s, 3 to 630 s, then 4 + floor((t - 630) / 120) (Revision 26; was 2 + floor((t - 270) / 120) from 270 s).
static func endless_spawn_count(t: float) -> int:
	if t < ENDLESS_COUNT_START:
		return 1
	if t < ENDLESS_COUNT3_FROM:
		return 2
	if t < ENDLESS_COUNT4_FROM:
		return 3
	return 4 + int(floor((t - ENDLESS_COUNT4_FROM) / ENDLESS_COUNT_STEP))


## Revision 26 (Codex for Rui): from 330 s the interval follows these points linearly, then stays at the last
## (0.45 s, ENDLESS_INTERVAL_MIN). At 330 s the original line is also 1.25 s, so the curve is continuous.
const ENDLESS_INTERVAL_POINTS := [[330.0, 1.25], [360.0, 1.1], [390.0, 1.0], [720.0, 0.45]]


## A10 run 4: the Endless spawn interval at elapsed time t (Revision 4.4, Claude's proposal; unchanged before 330 s).
static func endless_interval(t: float) -> float:
	var p: Array = ENDLESS_INTERVAL_POINTS
	if t < float(p[0][0]):
		return maxf(ENDLESS_INTERVAL_MIN, ENDLESS_INTERVAL_START - t / ENDLESS_INTERVAL_DROP)
	for i in range(1, p.size()):
		if t < float(p[i][0]):
			var a: Array = p[i - 1]
			var b: Array = p[i]
			return maxf(ENDLESS_INTERVAL_MIN, lerpf(float(a[1]), float(b[1]), (t - float(a[0])) / (float(b[0]) - float(a[0]))))
	return maxf(ENDLESS_INTERVAL_MIN, float(p[p.size() - 1][1]))
