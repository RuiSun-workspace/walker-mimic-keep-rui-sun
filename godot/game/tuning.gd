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
# Rui's playtest of R31 (2026-12-20): full HP was hard for an ordinary player at 290; "往后挪一下，你自己决定". Claude's
# measured choice is 285, the farthest back that keeps the who-first check on every seed: with the encounter bots, the
# right elements but the wrong movement lose 44.5-45.0 at 285 (56.0-56.5 at 290), ~16 at 280, and 0 at 270 and below,
# where who goes first would stop mattering (evidence/a10-enc2-iron/).
const ENC2_IRON_Y := 285.0
const ENC2_IRON_WARN := 1.5
# Endless spawns. Revision 31 (Codex-written instruction, Rui's order; replaces Revision 4.4's interval, 17.3/19.10's
# members per event and every slow-down window of Revisions 21-27): natural spawns are paid for per enemy. The first
# group comes at 1 s; from the next tick Main subtracts endless_spawn_rate(t) x delta / 60 from the enemies still owed
# and draws one group whenever that is <= 0, adding the group's size back (1, or PACK_SIZE for a slime pack) and keeping
# the remainder. Bosses and summons are not paid for. Types, unlock times, weights and positions are unchanged.
## [elapsed s, enemies per minute]; linear between points; after the last, +ENDLESS_RATE_SLOPE_AFTER per minute.
const ENDLESS_RATE_POINTS := [[0.0, 15.0], [120.0, 20.0], [150.0, 14.0], [180.0, 24.0], [240.0, 30.0], [300.0, 46.0],
	[360.0, 80.0], [420.0, 110.0], [480.0, 134.0], [540.0, 155.0], [600.0, 175.0], [660.0, 222.0], [720.0, 285.0]]
const ENDLESS_RATE_SLOPE_AFTER := 63.0      # enemies/min gained per minute after 12:00
const ENDLESS_TYPES: Array[StringName] = [&"scarecrow", &"shield", &"iron", &"slime"]   # draw order
const ENDLESS_UNLOCK := {&"scarecrow": 0.0, &"shield": 30.0, &"iron": 90.0, &"slime": 110.0}  # s; Claude's proposal
const ENDLESS_WEIGHT := {&"scarecrow": 4.0, &"shield": 2.0, &"iron": 1.0, &"slime": 1.0}     # Claude's proposal


# A10 run 8 level-up cards (CHANGE-BRIEF.md §2.6, Revision 13.1 thresholds, Revision 14 pool and levels;
# they replace the run-6 stand-ins of Revision 7.3). Endless only, and only in a run the title started.
# Numbers are the first build's (Revision 14.3, 14.5); Rui tunes them after playing.
## Revision 31: the first six thresholds in one table (Revision 23's and 26's overrides are folded in), then each gap
## CARD_GAP_STEP more than the last: 62, 76, 92, 110, 130, 152 ... (i >= 6: 50 + (i - 5) x (i + 6); was 72, 90, 110 ...).
const CARD_THRESHOLDS: Array[int] = [5, 12, 20, 30, 40, 50]
const CARD_GAP_STEP := 2
const CARD_OFFER_SIZE := 3             # §2.6: three cards, choose one
const CARD_INPUT_GUARD := 0.5          # s; input on a newly opened card screen is ignored (Revision 7.3)
const CARD_FLY_TIME := 0.6             # s; the cards fly out of Mimi's mouth to their row; the guard starts after (Revision 15.2)
const CARD_FLY_START_SCALE := 0.15     # presentation: the cards' size as they leave the mouth (Revision 15.2, "growing from small")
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
	# Revision 31 (replaces Revision 26's Blessing halves): arrow 0 of a release is the main arrow; each extra arrow deals
	# SIDE_ARROW_DAMAGE physical and SIDE_ELEC_SCALE of its shock, conduction and chain, and keeps every element effect.
	&"multishot": {"name": "Multishot", "max": 3, "requires": {}, "values": [2, 3, 5],
		"text": ["2 arrows side by side; the extra arrow deals 4 and 25 % lightning", "3 arrows in a fan; each extra arrow deals 4 and 25 % lightning", "5 arrows in a fan; each extra arrow deals 4 and 25 % lightning"]},
	# Revision 24 (Rui): offered only once Multishot is at level 2 (three arrows).
	&"homing": {"name": "Homing", "max": 1, "requires": {&"multishot": 2}, "values": [1],
		# Revision 27: without a mark, a fan's side arrows each seek a different enemy.
		"text": ["Arrows home in; without a mark, side arrows each seek a different enemy"]},
	&"quick_shot": {"name": "Quick Shot", "max": 3, "requires": {}, "values": [0.50, 0.43, 0.37],
		"text": ["An arrow every 0.50 s", "An arrow every 0.43 s", "An arrow every 0.37 s"]},
	# Revision 31: +10 per level on the main arrow only (was 14 / 18 / 24 on every arrow); extra arrows stay 4.
	&"sharp_arrows": {"name": "Sharp Arrows", "max": 3, "requires": {}, "values": [20.0, 30.0, 40.0],
		"text": ["The main arrow deals 20; extra arrows stay 4", "The main arrow deals 30; extra arrows stay 4", "The main arrow deals 40; extra arrows stay 4"]},
	# Revision 22 (Rui): Blaze also raises the first-ignition damage (IGNITE_DAMAGE 6 without the card).
	# Revision 24 (Rui, 07): on a plain straw scarecrow the ignition is 14 / 24 / 26 ("ignite_straw"); every other
	# enemy, bosses included, keeps 14 / 16 / 18 ("ignite").
	# Revision 31: burn 8 / 12 / 16 per s (was 6 / 8 / 10), straw ignition 14 / 22 / 30 (was 14 / 24 / 26); other bodies
	# keep 14 / 16 / 18; a standing shield's own burn is unchanged (SHIELD_BURN_DPS).
	&"blaze": {"name": "Blaze", "max": 3, "requires": {}, "values": [8.0, 12.0, 16.0], "ignite": [14.0, 16.0, 18.0],
		"ignite_straw": [14.0, 22.0, 30.0],
		"text": ["Burning deals 8 per second for 4 s; igniting deals 14",
			"Burning deals 12 per second for 4 s; igniting deals 16 (22 on straw)",
			"Burning deals 16 per second for 4 s; igniting deals 18 (30 on straw)"]},
	# Revision 23: 130 / 170 / 210 px (was 100 / 140 / 180), spread checks every 0.5 s (was 1 s).
	# Revision 31: the main fire arrow's first hit also deals "area" (18 / 36 / 54) to the others within the same radius
	# (Arrow._area(); replaces Revision 26-28's Blessing pulse).
	&"wildfire": {"name": "Wildfire", "max": 3, "requires": {}, "values": [130.0, 170.0, 210.0], "area": [18.0, 36.0, 54.0],
		"text": ["Burning scarecrows light others within 3.25 m; the main fire arrow's first hit deals 18 within 3.25 m",
			"Burning scarecrows light others within 4.25 m; the main fire arrow's first hit deals 36 within 4.25 m",
			"Burning scarecrows light others within 5.25 m; the main fire arrow's first hit deals 54 within 5.25 m"]},
	&"frost": {"name": "Frost", "max": 3, "requires": {}, "values": [4.0, 5.0, 5.0],
		"text": ["Chill and freeze last 4 s", "Chill and freeze last 5 s", "Chill and freeze last 5 s; ice freezes chilled enemies 1.5 s"]},
	# Revision 17.2 (first numbers): Brittle = extra damage share a chilled enemy takes (x2 when frozen);
	# Frost Nova = the radius (px) an ice hit chills (and freezes slimes) around the struck enemy.
	# Revision 31: 40 / 55 / 70 % (was 40 / 70 / 100 %); still doubled while frozen.
	&"brittle": {"name": "Brittle", "max": 3, "requires": {}, "values": [0.4, 0.55, 0.7],
		"text": ["Chilled enemies take 40 % more damage", "Chilled enemies take 55 % more damage; frozen ones shatter (10 within 2.5 m)", "Chilled enemies take 70 % more damage; frozen ones shatter (10 within 2.5 m)"]},
	# Revision 23: 110 / 150 / 190 px (was 90 / 130 / 170).
	# Revision 31: the main ice arrow's first hit also deals "area" (20 / 32 / 44) within FROST_NOVA_AREA_RADIUS (3.25 m);
	# the chill radius is unchanged.
	&"frost_nova": {"name": "Frost Nova", "max": 3, "requires": {}, "values": [110.0, 150.0, 190.0], "area": [20.0, 32.0, 44.0],
		"text": ["Ice hits chill enemies within 2.75 m; the main ice arrow's first hit deals 20 within 3.25 m",
			"Ice hits chill enemies within 3.75 m; the main ice arrow's first hit deals 32 within 3.25 m",
			"Ice hits chill enemies within 4.75 m; the main ice arrow's first hit deals 44 within 3.25 m"]},
	# Revision 31: "values" is the conduction factor 1 / 1.25 / 1.5 (was 1 / 1.5 / 2), "shock" 6 / 9 / 12 (was 8 / 12 / 16).
	&"high_voltage": {"name": "High Voltage", "max": 3, "requires": {}, "values": [1.0, 1.25, 1.5], "shock": [6.0, 9.0, 12.0],
		"text": ["Lightning shocks scarecrows for 6", "Shock 9, conduction x1.25", "Shock 12, conduction x1.5"]},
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


## The card XP of the i-th threshold offer (0-based): CARD_THRESHOLDS for i < 6, then each gap CARD_GAP_STEP more
## than the last (Revision 31: 62, 76, 92 ...; the 47th, i = 46, is 2182).
static func card_threshold(i: int) -> int:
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
# same kind twice in a row. Revision 31: the n-th boss has its base HP x boss_hp_multiplier(n) and nothing else.
const BOSS_EVERY := 150.0
const BOSS_KINDS: Array[StringName] = [&"straw_giant", &"iron_colossus", &"slime_mother"]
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

## Revision 31 (replaces Revision 19.12's time factor, 17.6's 1.6^(n-1) and Revision 26-27's ordinal multipliers): the
## n-th boss's whole HP multiplier, 1.15 + 1.10 k + 0.18 k^2 with k = n - 1 (1.15, 2.43, 4.07, 6.07, 8.43, 11.15 ...).
const BOSS_HP_POLY: Array[float] = [1.15, 1.10, 0.18]


static func boss_hp_multiplier(n: int) -> float:
	var k := float(n - 1)
	return BOSS_HP_POLY[0] + BOSS_HP_POLY[1] * k + BOSS_HP_POLY[2] * k * k


## Revision 31: the Endless HP factor of an ordinary enemy (summons included) of `type` spawned at elapsed t, set once at
## spawn: 1 + 0.08 x^2 / (x + 0.5) + q x^2 with x = max(0, (t - 120) / 60), q = 0.008 (0.004 for a slime). Exactly 1.0
## up to 120 s, with zero slope there. Bosses never take it.
const ENDLESS_HP_START := 120.0
const ENDLESS_HP_A := 0.08
const ENDLESS_HP_Q := 0.008
const ENDLESS_HP_Q_SLIME := 0.004


static func endless_mob_hp_factor(t: float, type: StringName = &"scarecrow") -> float:
	var x := maxf(0.0, (t - ENDLESS_HP_START) / 60.0)
	if x <= 0.0:
		return 1.0
	var q := ENDLESS_HP_Q_SLIME if type == &"slime" else ENDLESS_HP_Q
	return 1.0 + ENDLESS_HP_A * x * x / (x + 0.5) + q * x * x


const STORM_FAST_PERIOD := 5.5         # Revision 28 (was 4.0)
# Revision 22 (Rui, after playing Revision 21):
# - a fire arrow that sets an enemy's own body burning (it was not burning before the hit) deals IGNITE_DAMAGE at once
#   (Blaze: its "ignite" values); a refresh, a Wildfire spread and a standing shield catching fire deal none;
# - the first FIRST_OFFERS_WITH_OUTPUT threshold offers always hold at least one OUTPUT_CARDS card;
# - (Revision 31 removed the slower spawns while the first boss lives);
# - iron and shield-scarecrow kills give ENEMY_XP card progress (2); every other enemy gives 1.
const IGNITE_DAMAGE := 6.0
const FIRST_OFFERS_WITH_OUTPUT := 3
const OUTPUT_CARDS: Array[StringName] = [&"pierce", &"multishot", &"quick_shot", &"sharp_arrows", &"blaze",
	&"wildfire", &"high_voltage", &"chain_lightning", &"melt", &"overload", &"brittle", &"frost_nova", &"storm"]
const ENEMY_XP := {&"iron": 2, &"shield": 2}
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
const IGNITE_STRAW_TABLE := true      # 07: plain straw takes the "ignite_straw" values (Revision 31: 14 / 22 / 30)

# Revision 31 (Codex-written instruction, Rui's order; Mimi's Blessing of Revisions 26-29 is removed): arrow 0 of each
# release is the main arrow (a lone arrow; Multishot Lv 1's first; a fan's centre); every other arrow is an extra arrow
# from Multishot. The main arrow deals RunMods.arrow_damage() (10, or Sharp Arrows' 20 / 30 / 40) and the full shock,
# conduction and chain; each extra arrow deals SIDE_ARROW_DAMAGE physical and SIDE_ELEC_SCALE of its shock, conduction
# and of each jump of the chain it starts (taken once, not per jump); every other element effect is its own. Storm is
# not scaled. The main arrow's first hit also deals the Wildfire (fire) or Frost Nova (ice) "area" damage to the others
# around the hit (Arrow._area(): no boss, no standing shield, iron half, flat, no status, no reaction, no recursion).
const SIDE_ARROW_DAMAGE := 4.0
const SIDE_ELEC_SCALE := 0.25
const FROST_NOVA_AREA_RADIUS := 130.0                          # 3.25 m


## A length in px written for the player, in metres ("3.25 m").
static func metres(px: float) -> String:
	var t := String.num(px / PX_PER_M, 2)
	if t.ends_with(".0"):
		t = t.left(-2)
	return "%s m" % t


## Revision 31: the natural spawn rate (enemies per minute) at elapsed t: ENDLESS_RATE_POINTS linearly, then the last
## value + ENDLESS_RATE_SLOPE_AFTER per minute.
static func endless_spawn_rate(t: float) -> float:
	var p: Array = ENDLESS_RATE_POINTS
	if t <= float(p[0][0]):
		return float(p[0][1])
	for i in range(1, p.size()):
		if t < float(p[i][0]):
			var a: Array = p[i - 1]
			var b: Array = p[i]
			return lerpf(float(a[1]), float(b[1]), (t - float(a[0])) / (float(b[0]) - float(a[0])))
	var last: Array = p[p.size() - 1]
	return float(last[1]) + ENDLESS_RATE_SLOPE_AFTER * (t - float(last[0])) / 60.0
