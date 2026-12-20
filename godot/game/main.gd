class_name Game
extends Node2D
## One run of Mimic Keep. Owns the run state (gate HP, elapsed time, kills, win/lose), the mode, spawning
## and rng. Restart with R/Enter at the end (same mode; an encounter also gets its fixed seed back).
## A10 run 4 (CHANGE-BRIEF.md §2.5, Revision 4): the mode. PROTOTYPE, the default, is today's 90 s wave
## with exactly today's code path and rng calls (§11); ENCOUNTER_1/2 replay a fixed timed table from a
## fixed seed and are won at SURVIVE_TIME; ENDLESS ramps and ends only when the gate falls.

signal state_changed(new_state: State)
## A10 run 6 (Revision 7.1): only a run the title started listens to these (front/app.gd).
signal title_requested
signal settings_requested(return_focus: Control)
## A10 run 6: card_offer was filled (Endless, menus on); game/run_menus.gd opens the card screen.
signal card_offered
## A10 run 8, presentation only: a Storm discharge struck (World/CardFx flashes the screen).
signal storm_discharged

enum State { PLAYING, WON, LOST }
## A10 run 4. Written only by this script, through start_mode(); everyone else only reads it.
enum Mode { PROTOTYPE, ENCOUNTER_1, ENCOUNTER_2, ENDLESS }

const SCARECROW_SCENE := preload("res://game/scarecrow.tscn")
## A10 run 2: one scene per enemy type, by enemy_type(). Straw uses SCARECROW_SCENE, as before.
const ENEMY_SCENES := {
	&"scarecrow": SCARECROW_SCENE,
	&"shield": preload("res://game/shield_scarecrow.tscn"),
	&"iron": preload("res://game/iron.tscn"),
	&"slime": preload("res://game/water_slime.tscn"),
	# A10 run 8c bosses (Revision 17.6): spawned by the Endless boss timer (and tests) through spawn_boss().
	&"straw_giant": preload("res://game/straw_giant.tscn"),
	&"iron_colossus": preload("res://game/iron_colossus.tscn"),
	&"slime_mother": preload("res://game/slime_mother.tscn"),
}
const ARCHER_START := Vector2(640, 572)
## A timed event fires on the first tick whose elapsed time is at least its time minus this (elapsed is a
## sum of 1/60 s deltas and can land a hair under a whole second).
const EVENT_EPSILON := 1e-6

@export var spawning_enabled := true
## Test-only (A9 Step B): false = ignore the gate damage scarecrows report. Set only by the steering
## previews (S2, S3) and tests; the game keeps true. This script stays the only writer of gate_hp.
@export var gate_damage_enabled := true
## (start, end) spawn interval used instead of Tuning's when non-zero; only tools/balance_sim.gd sets it.
var spawn_interval_override := Vector2.ZERO
## A10 run 2 preview (PROTOTYPE mode only): empty (the default) = today's prototype wave, exactly.
## Non-empty = every spawn event draws one entry with rng; &"slime" spawns a pack of PACK_SIZE slimes.
## Set only by previews/enemy_playground.tscn (and tests). This script still does all spawning.
var spawn_table: Array[StringName] = []

var mode: Mode = Mode.PROTOTYPE
var state: State = State.PLAYING
var gate_hp: float = Tuning.GATE_HP
## Physics seconds since the run started. Stops when the run ends (World disabled, _physics_process
## returns), so in ENDLESS it is the time survived once state is LOST.
var elapsed := 0.0
var kills := 0
## Revision 22: card progress. Each kill adds Tuning.ENEMY_XP of its type (iron, shield 2; others 1); the card
## thresholds compare this, not kills (the HUD still counts kills).
var card_xp := 0
var _first_boss: Scarecrow = null
## Revision 23: Storm has been shown in a threshold offer since it became available (once per run).
var storm_guaranteed := false
## Revision 23: bosses killed this run (the end screen shows it).
var bosses_killed := 0
var spawn_timer := 0.0
var next_spawn_index := 0          # A9: the spawn order steering breaks ties by; zeroed in reset()
var spawn_events := 0              # A9: spawn events since the start of the run (R9 packs); zeroed in reset()
## Revision 31 (Endless): the enemies still owed before the next natural group; -1 until the first group at 1 s.
## Written only by _endless_tick() and reset(); tests read it.
var spawn_owed := -1.0
var rng := RandomNumberGenerator.new()

## A10 run 6 (Revision 7.1): true only in a run the title started; front/app.gd sets it before add_child.
## False (the default) = main.tscn on its own and the previews: no pause menu, end buttons or cards, and
## every line below behaves exactly as before run 6.
var menus_enabled := false
## A10 run 6 card state (§2.6), run 8 pool and levels (Revision 13.1, 14). Written only by this script
## (reset(), _offer_cards(), take_card()); the card screen, HUD and tests only read it.
var card_offer: Array[StringName] = []
var cards_taken: Array[StringName] = []   # every take, in order (a card taken twice appears twice)
var offers_made := 0                      # offers since the start of the run; the next is at card_threshold()
var next_card_kills := Tuning.card_threshold(0)
var gate_damage_factor := 1.0      # Thick Gate's level value; 1.0 without it, and amount * 1.0 is exact
## A10 run 8: the card levels of this run. This script is the only writer of mods.levels; the archer and
## every enemy hold the same reference and only read it.
var mods := RunMods.new()
## A10 run 8: the card draw's own generator (Revision 14.2), separate from `rng`, so the spawn sequence
## never depends on the cards. Randomized once in _ready(), never reseeded by reset(); a test sets its seed.
var card_rng := RandomNumberGenerator.new()
## A10 run 8 Storm: seconds until the next discharge (set to the period when the card is taken).
var storm_left := 0.0
## Revision 21: Encounter 2's irons still to come: [time, position], oldest first (World/CardFx reads it).
var pending_irons: Array = []
## A10 run 8c bosses (Revision 17.6, 17.8). Written only by this script; zeroed in reset().
var bosses_spawned := 0                  # bosses this run (the n of 1.6^(n-1))
var last_boss: StringName = &""          # the kind of the last boss (the next is never the same)
var pending_boss_offers := 0             # boss kills whose extra card offer has not opened yet
var offer_is_bonus := false              # the open offer came from a boss kill (no threshold used)
## The boss draw's own generator, separate from `rng` and `card_rng`, so neither the spawn sequence nor the
## card draws depend on bosses. Randomized once in _ready(), never reseeded by reset(); a test sets its seed.
var boss_rng := RandomNumberGenerator.new()

var _schedule: Array = []          # encounters: [time, kind] in firing order; built in reset()
var _next_event := 0
## A10 run 5: the save file (CHANGE-BRIEF.md §7). Null in a test session unless the test calls
## use_save_file(); written only by use_save_file(). Read it through save_store.
var _save: SaveStore = null
var save_store: SaveStore:
	get:
		return _save

@onready var world: Node2D = $World
@onready var enemies: Node2D = $World/Enemies
@onready var arrows: Node2D = $World/Arrows
@onready var archer: Archer = $World/Archer


func _ready() -> void:
	rng.randomize()
	card_rng.randomize()
	boss_rng.randomize()
	archer.arrows_parent = arrows
	archer.mods = mods
	# A10 run 5: a game session saves to user://save.json. A test session is started with
	# --script res://tests/<test>.gd, which makes the SceneTree an instance of the test script; a normal
	# launch (game, editor, the play previews) has a plain SceneTree. A test session saves nothing unless
	# the test calls use_save_file() with its own path.
	# A10 run 6: a run the title started already holds the session's store (use_save_store()).
	if _save == null and get_tree().get_script() == null:
		use_save_file(SaveStore.DEFAULT_PATH)
	if menus_enabled:                                 # A10 run 6: loaded only here, never by main.tscn alone
		var menus := (load("res://game/run_menus.tscn") as PackedScene).instantiate()
		menus.name = "RunMenus"
		add_child(menus)
	reset()


## A10 run 5: the only writer of the save store. Opens (and loads) the save file at `path`.
func use_save_file(path: String) -> void:
	_save = SaveStore.new(path)
	_save.load_file()


## A10 run 6: a run the title started uses the session's one store (front/app.gd owns it), so a file
## loaded once is not loaded again (a newer file keeps saving off for the whole session, §7). Called
## before add_child.
func use_save_store(store: SaveStore) -> void:
	_save = store


## A10 run 6: Quit to title. Freezes the run first, so nothing (no tick, no gate damage, no record) happens
## between this call and front/app.gd freeing this node; an abandoned run records nothing (§7).
func quit_to_title() -> void:
	world.process_mode = Node.PROCESS_MODE_DISABLED
	process_mode = Node.PROCESS_MODE_DISABLED
	title_requested.emit()


## A10 run 6: the pause menu's Settings button; front/app.gd shows the one Settings panel.
func request_settings(return_focus: Control) -> void:
	settings_requested.emit(return_focus)


## Cards are offered only in Endless, and only in a run the title started (§2.6, Revision 7.1).
func cards_enabled() -> bool:
	return menus_enabled and mode == Mode.ENDLESS


## A10 run 8: a card's current level in this run (0 = not taken).
func card_level(id: StringName) -> int:
	return mods.level(id)


## A copy of every card level (read-only view for the HUD, the card screen and tests).
var card_levels: Dictionary:
	get:
		return mods.levels.duplicate()


## The cards that may be offered now (Revision 14.2): below their maximum level, and every required card
## at its required level (Storm), in pool order.
func available_cards() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in Tuning.CARDS:
		var card: Dictionary = Tuning.CARDS[id]
		if mods.level(id) >= int(card["max"]):
			continue
		var ok := true
		for req: StringName in card["requires"]:
			ok = ok and mods.level(req) >= int(card["requires"][req])
		if ok:
			out.append(id)
	return out


## Revision 14.2: k distinct cards drawn at random from `avail` with `r` (a partial Fisher-Yates); fewer
## when fewer are available. Static so a test can predict an offer from the same seed.
static func draw_cards(avail: Array[StringName], r: RandomNumberGenerator, k: int) -> Array[StringName]:
	var pool := avail.duplicate()
	var out: Array[StringName] = []
	for i in mini(k, pool.size()):
		var j := r.randi_range(i, pool.size() - 1)
		var tmp: StringName = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
		out.append(pool[i])
	return out


## `bonus` = a boss kill's extra offer (Revision 17.6): it uses up one pending offer and never touches
## offers_made or next_card_kills, so the kill thresholds are unchanged.
func _offer_cards(bonus: bool = false) -> void:
	if bonus:
		pending_boss_offers -= 1
	else:
		offers_made += 1
		next_card_kills = Tuning.card_threshold(offers_made)
	offer_is_bonus = bonus
	var avail := available_cards()
	if avail.is_empty():
		return
	card_offer = draw_cards(avail, card_rng, Tuning.CARD_OFFER_SIZE)
	if not bonus and offers_made <= Tuning.FIRST_OFFERS_WITH_OUTPUT:
		card_offer = guarantee_output(card_offer, avail, card_rng)
	# Revision 23: the first threshold offer after Storm becomes available shows Storm in one slot (the last, if
	# the draw lacks it); the player may still pass it over. Once per run; no extra offer and no rng call.
	if not bonus and not storm_guaranteed and avail.has(&"storm"):
		storm_guaranteed = true
		if not card_offer.has(&"storm"):
			card_offer[card_offer.size() - 1] = &"storm"
	card_offered.emit()


## Revision 22: if `offer` holds no Tuning.OUTPUT_CARDS card, its last card is replaced by one drawn with `r` from
## the available output cards (in pool order); unchanged (and no rng call) otherwise. Static so a test can predict it.
static func guarantee_output(offer: Array[StringName], avail: Array[StringName], r: RandomNumberGenerator) -> Array[StringName]:
	for id in offer:
		if Tuning.OUTPUT_CARDS.has(id):
			return offer
	var pick: Array[StringName] = []
	for id in avail:
		if Tuning.OUTPUT_CARDS.has(id) and not offer.has(id):
			pick.append(id)
	if pick.is_empty() or offer.is_empty():
		return offer
	var out := offer.duplicate()
	out[out.size() - 1] = pick[r.randi_range(0, pick.size() - 1)]
	return out


## Takes one offered card: raises its level by one (Revision 14.2) and closes the offer. Returns false if
## `id` is not on offer.
func take_card(id: StringName) -> bool:
	if not card_offer.has(id):
		return false
	mods.levels[id] = mods.level(id) + 1
	match id:
		&"thick_gate":
			gate_damage_factor = mods.gate_factor()
		&"storm":
			storm_left = mods.storm_period()      # Revision 14.6: the period starts when the card is taken (7 s, Revision 28)
	cards_taken.append(id)
	card_offer.clear()
	offer_is_bonus = false
	return true


## The save slot of the current mode ("" = not recorded: the prototype wave).
func save_slot() -> String:
	match mode:
		Mode.ENCOUNTER_1:
			return "encounter_1"
		Mode.ENCOUNTER_2:
			return "encounter_2"
		Mode.ENDLESS:
			return SaveStore.ENDLESS_SLOT
	return ""


## A10 run 4: the only way the mode changes. Starts a fresh run in `m` (reset() reseeds an encounter).
func start_mode(m: Mode) -> void:
	mode = m
	reset()


func reset() -> void:
	for child in enemies.get_children() + arrows.get_children():
		if child.is_in_group("enemies"):
			child.remove_from_group("enemies")
		child.queue_free()
	gate_hp = Tuning.GATE_HP
	elapsed = 0.0
	kills = 0
	card_xp = 0
	spawn_timer = 1.0
	next_spawn_index = 0
	spawn_events = 0
	spawn_owed = -1.0
	archer.position = ARCHER_START
	archer.fire_cooldown = 0.0
	archer.cancel_shot()
	archer.reset_element()
	archer.clear_mark()                # A10 run 8c: a restart clears the mouse mark (Revision 17.1)
	card_offer.clear()                 # A10 run 6: a restart clears the card state
	cards_taken.clear()
	offers_made = 0
	next_card_kills = Tuning.card_threshold(0)
	gate_damage_factor = 1.0
	mods.levels.clear()                # A10 run 8: every card level back to 0 (same RunMods object)
	storm_left = 0.0
	bosses_spawned = 0                 # A10 run 8c: the boss schedule starts again (boss_rng is not reseeded)
	_first_boss = null
	storm_guaranteed = false
	bosses_killed = 0
	last_boss = &""
	pending_boss_offers = 0
	offer_is_bonus = false
	# A10 run 4: PROTOTYPE and ENDLESS make no rng call here (today's rng sequence is untouched).
	match mode:
		Mode.ENCOUNTER_1:
			rng.seed = Tuning.ENCOUNTER_1_SEED
		Mode.ENCOUNTER_2:
			rng.seed = Tuning.ENCOUNTER_2_SEED
	_schedule = encounter_schedule(mode)
	_next_event = 0
	pending_irons.clear()
	world.process_mode = Node.PROCESS_MODE_INHERIT
	_set_state(State.PLAYING)


## A short name for the HUD (and later the menus).
func mode_name() -> String:
	match mode:
		Mode.ENCOUNTER_1:
			return "Encounter 1"
		Mode.ENCOUNTER_2:
			return "Encounter 2"
		Mode.ENDLESS:
			return "Endless"
	return "Prototype"


## Whether the run is won by surviving SURVIVE_TIME (every mode but ENDLESS).
func has_time_limit() -> bool:
	return mode != Mode.ENDLESS


func spawn_scarecrow(at: Vector2, type: StringName = &"scarecrow") -> Scarecrow:
	return _spawn(at, type, 1.0, false)


## The one place an enemy is made. hp_scale and summoned are set before the enemy enters the tree (a boss's
## _ready() sets its own hp from hp_scale); this script never writes hp (Revision 16.4's growth was removed by
## Revision 17.3).
func _spawn(at: Vector2, type: StringName, hp_scale: float, summoned: bool) -> Scarecrow:
	var s := (ENEMY_SCENES[type] as PackedScene).instantiate() as Scarecrow
	s.position = at
	s.spawn_index = next_spawn_index
	s.mods = mods                      # A10 run 8: read-only reference to the run's card levels
	# Revision 31: in Endless an ordinary enemy or summon takes endless_mob_hp_factor() of its own type at this tick, once
	# (enemies already out never grow); a boss takes only its boss_hp_multiplier(n) (hp_scale from spawn_boss()).
	# Outside Endless, and in Endless up to 120 s, the factor is exactly 1.0.
	var f := 1.0
	if mode == Mode.ENDLESS and not s.is_boss():
		f = Tuning.endless_mob_hp_factor(elapsed, s.enemy_type())
	s.hp_scale = hp_scale * f
	s.summoned = summoned
	if s is SlimeMother:               # A10 run 8d: read-only reference for its Leap; its Split asks Main for slimes
		(s as SlimeMother).archer = archer
		(s as SlimeMother).split_requested.connect(_on_split_requested.bind(s))
	next_spawn_index += 1
	var xp: int = int(Tuning.ENEMY_XP.get(s.enemy_type(), 1))
	s.died.connect(func() -> void:
		kills += 1
		card_xp += xp
		if xp > 1 and cards_enabled():                # Revision 23: a gold "+2 XP" over the kill (presentation)
			get_tree().call_group(&"chain_fx", &"add_xp_pop", s.global_position, xp))
	s.attacking_gate.connect(_on_attacking_gate)
	if s.is_boss():                    # A10 run 8c: a boss asks for summons; its death brings an extra offer
		s.summon_requested.connect(_on_summon_requested.bind(s))
		s.died.connect(_on_boss_died)
	enemies.add_child(s)
	return s


## A10 run 8c (Revision 17.6): one boss of `kind` at `at`; it is the next boss of the run (bosses_spawned + 1)
## and gets that boss's HP scale (Revision 31: boss_hp_multiplier(n), nothing else). The Endless timer calls it.
func spawn_boss(kind: StringName, at: Vector2) -> Scarecrow:
	bosses_spawned += 1
	last_boss = kind
	var b := _spawn(at, kind, Tuning.boss_hp_multiplier(bosses_spawned), false)
	if bosses_spawned == 1:
		_first_boss = b
	return b


## Revision 23: seconds until the next boss while it is at most Tuning.BOSS_WARNING away (Endless, spawning on,
## playing); -1 otherwise. Read-only (the HUD warning).
func boss_warning_left() -> float:
	if mode != Mode.ENDLESS or not spawning_enabled or state != State.PLAYING:
		return -1.0
	var left := Tuning.BOSS_EVERY * (bosses_spawned + 1) - elapsed
	return left if left > 0.0 and left <= Tuning.BOSS_WARNING else -1.0


## Revision 22: the run's first boss is alive (read-only).
func first_boss_alive() -> bool:
	return is_instance_valid(_first_boss) and not _first_boss.is_dead() and not _first_boss.is_queued_for_deletion()


## A boss kill opens an extra card offer at once, where cards are offered (Revision 17.6).
func _on_boss_died() -> void:
	if state == State.PLAYING:
		bosses_killed += 1
	if cards_enabled() and state == State.PLAYING:
		pending_boss_offers += 1


## The boss timer (Endless only, while spawning): a boss on the first tick at or after 150, 300, 450 ... s;
## kind from draw_boss(), then x, both from boss_rng.
func _boss_tick() -> void:
	if elapsed < Tuning.BOSS_EVERY * (bosses_spawned + 1) - EVENT_EPSILON:
		return
	var kind := draw_boss(boss_rng, last_boss)
	var x := boss_rng.randf_range(Tuning.BOSS_X_MIN, Tuning.BOSS_X_MAX)
	spawn_boss(kind, Vector2(x, Tuning.BOSS_SPAWN_Y))


## Revision 17.6: the next boss kind, uniform among the kinds that are not `last` (all three for the first).
static func draw_boss(r: RandomNumberGenerator, last: StringName) -> StringName:
	var kinds: Array[StringName] = []
	for k: StringName in Tuning.BOSS_KINDS:
		if k != last:
			kinds.append(k)
	return kinds[r.randi_range(0, kinds.size() - 1)]


## A boss's summon (Revision 17.8): placed round the boss with no rng call, x kept in [60, 1220] and y at
## most SCARECROW_STOP_Y - 20; each summoned enemy has summoned = true.
##   Straw Giant: (x - 80, y), (x + 80, y), (x, y - 90). Iron Colossus: one at x - 90, then x + 90, alternating.
##   Slime Mother: a pack (PACK_SIZE, PACK_GAP) centred on x at y - 90.
func _on_summon_requested(type: StringName, count: int, n: int, boss: Scarecrow) -> void:
	if state != State.PLAYING or not is_instance_valid(boss):
		return
	var b := boss.position
	var at: Array[Vector2] = []
	match type:
		&"scarecrow":
			at.append(b + Vector2(-Tuning.BOSS_SUMMON_SIDE, 0))
			at.append(b + Vector2(Tuning.BOSS_SUMMON_SIDE, 0))
			at.append(b + Vector2(0, -Tuning.BOSS_SUMMON_UP))
		&"iron":
			at.append(b + Vector2(-Tuning.BOSS_IRON_SIDE if n % 2 == 1 else Tuning.BOSS_IRON_SIDE, 0))
		_:
			var half := Tuning.PACK_GAP * (count - 1) / 2.0
			for k in count:
				at.append(b + Vector2(-half + k * Tuning.PACK_GAP, -Tuning.BOSS_SUMMON_UP))
	for p: Vector2 in at.slice(0, count):
		_spawn(summon_position(p), type, 1.0, true)


## A10 run 8d (Revision 19.9, Q11): the Slime Mother's Split: `count` slimes at her x -/+ MOTHER_SPLIT_SIDE (then
## +/- again for more), at her y, through summon_position(); each has summoned = true. No rng call.
func _on_split_requested(count: int, boss: Scarecrow) -> void:
	if state != State.PLAYING or not is_instance_valid(boss):
		return
	for k in count:
		var side := (-1.0 if k % 2 == 0 else 1.0) * Tuning.MOTHER_SPLIT_SIDE * float(k / 2 + 1)
		_spawn(summon_position(boss.position + Vector2(side, 0.0)), &"slime", 1.0, true)


## Where a summon offset from the boss lands: x kept in [60, 1220], y at most SCARECROW_STOP_Y - 20.
static func summon_position(p: Vector2) -> Vector2:
	return Vector2(clampf(p.x, 60.0, Tuning.VIEW.x - 60.0), minf(p.y, Tuning.SCARECROW_STOP_Y - 20.0))


func spawn_interval() -> float:
	var t := clampf(elapsed / Tuning.SURVIVE_TIME, 0.0, 1.0)
	if spawn_interval_override != Vector2.ZERO:
		return lerpf(spawn_interval_override.x, spawn_interval_override.y, t)
	return lerpf(Tuning.SPAWN_INTERVAL_START, Tuning.SPAWN_INTERVAL_END, t)


func _physics_process(delta: float) -> void:
	if state != State.PLAYING:
		return
	# A10 run 6: an offer pauses the tree (run_menus.gd) before this tick advances anything.
	# A10 run 8c: a boss kill's extra offer (pending_boss_offers) comes after a threshold offer due on the same tick.
	if cards_enabled() and card_offer.is_empty() and (card_xp >= next_card_kills or pending_boss_offers > 0):
		_offer_cards(card_xp < next_card_kills)
		if not card_offer.is_empty():
			return
	elapsed += delta
	if has_time_limit() and elapsed >= Tuning.SURVIVE_TIME:
		_end(State.WON)
		return
	_tick_cards(delta)                 # A10 run 8: Repairer and Storm; nothing without those cards
	if not spawning_enabled:
		return
	match mode:
		Mode.PROTOTYPE:
			spawn_timer -= delta
			if spawn_timer <= 0.0:
				spawn_events += 1
				if not spawn_table.is_empty():           # A10 run 2 preview only; empty by default
					_spawn_from_table()
				elif elapsed >= Tuning.PACK_START and spawn_events % Tuning.PACK_EVERY == 0:
					_spawn_pack()
				else:                                   # today's code path, unchanged (F7)
					spawn_timer += spawn_interval()
					spawn_scarecrow(Vector2(rng.randf_range(60.0, Tuning.VIEW.x - 60.0), -40.0))
		Mode.ENDLESS:
			_boss_tick()                  # A10 run 8c: a boss every BOSS_EVERY s (boss_rng only)
			_endless_tick(delta)
		_:
			_encounter_tick()


## A9 R9: PACK_SIZE scarecrows PACK_GAP apart at y -40, centred at one rng x drawn so that every member
## stays inside the x range a single spawn uses; the next spawn waits PACK_TIMER_SCALE intervals.
func _spawn_pack(type: StringName = &"scarecrow") -> void:
	spawn_timer += spawn_interval() * Tuning.PACK_TIMER_SCALE
	_place_pack(type)


## The pack shape alone (one rng draw, then PACK_SIZE spawns); the caller owns the timer.
func _place_pack(type: StringName) -> void:
	var half := Tuning.PACK_GAP * (Tuning.PACK_SIZE - 1) / 2.0
	var cx := rng.randf_range(60.0 + half, Tuning.VIEW.x - 60.0 - half)
	for k in Tuning.PACK_SIZE:
		spawn_scarecrow(Vector2(cx - half + k * Tuning.PACK_GAP, -40.0), type)


## A10 run 2 (PROTOTYPE preview only): one spawn event drawn from spawn_table.
func _spawn_from_table() -> void:
	var type: StringName = spawn_table[rng.randi_range(0, spawn_table.size() - 1)]
	if type == &"slime":
		_spawn_pack(type)                             # slimes come in packs of three (§2.4)
	else:
		spawn_timer += spawn_interval()
		spawn_scarecrow(Vector2(rng.randf_range(60.0, Tuning.VIEW.x - 60.0), -40.0), type)


# ---- A10 run 4: encounters and endless -------------------------------------------------------------

## The timed table of an encounter (Revision 4.1, 4.2): [time, kind] sorted by time; on one tick a
## scarecrow fires before a slime pack. Empty for PROTOTYPE and ENDLESS.
static func encounter_schedule(m: Mode) -> Array:
	var events: Array = []
	match m:
		Mode.ENCOUNTER_1:
			var t := Tuning.ENC1_SCARECROW_FIRST
			while t < Tuning.SURVIVE_TIME:
				events.append([t, 0, &"scarecrow"])
				t += Tuning.ENC1_SCARECROW_EVERY
			for p: float in Tuning.ENC1_SLIME_PACK_TIMES:
				events.append([p, 1, &"slime_pack"])
		Mode.ENCOUNTER_2:
			for g: float in Tuning.ENC2_GROUP_TIMES:
				events.append([g, 0, &"group"])
			events.append([Tuning.ENC2_SLIME_PACK_TIME, 1, &"slime_pack"])
	events.sort_custom(func(a: Array, b: Array) -> bool:
		return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var out: Array = []
	for e: Array in events:
		out.append([e[0], e[2]])
	return out


func _encounter_tick() -> void:
	while _next_event < _schedule.size() and elapsed >= float(_schedule[_next_event][0]) - EVENT_EPSILON:
		var kind: StringName = _schedule[_next_event][1]
		_next_event += 1
		spawn_events += 1
		match kind:
			&"scarecrow":
				spawn_scarecrow(Vector2(rng.randf_range(60.0, Tuning.VIEW.x - 60.0), -40.0))
			&"slime_pack":
				_place_pack(&"slime")
			&"group":
				# Encounter 2's fixed formation: iron at cx, the shields ENC2_SHIELD_OFFSET either side.
				var cx := rng.randf_range(Tuning.ENC2_IRON_X_MIN, Tuning.ENC2_IRON_X_MAX)
				spawn_scarecrow(Vector2(cx - Tuning.ENC2_SHIELD_OFFSET, -40.0), &"shield")
				spawn_scarecrow(Vector2(cx + Tuning.ENC2_SHIELD_OFFSET, -40.0), &"shield")
				# Revision 21: the iron comes ENC2_IRON_WARN s later at (cx, ENC2_IRON_Y); CardFx draws the warning.
				pending_irons.append([elapsed + Tuning.ENC2_IRON_WARN, Vector2(cx, Tuning.ENC2_IRON_Y)])
	_spawn_pending_irons()


## Revision 21: Encounter 2's warned irons, each at its time (no rng call: the x was drawn with the group).
func _spawn_pending_irons() -> void:
	while not pending_irons.is_empty() and elapsed >= float(pending_irons[0][0]) - EVENT_EPSILON:
		var p: Array = pending_irons.pop_front()
		spawn_scarecrow(p[1], &"iron")


## Revision 4.4: one event whenever the timer runs out; the type is drawn by weight from the types
## unlocked at this elapsed time, then (single enemies) the x. A slime event is a pack and the next event
## waits PACK_TIMER_SCALE intervals.
## Revision 17.3, 17.8: an event brings Tuning.endless_spawn_count(elapsed) members; each draws its own type,
## then its x (or the pack's x), in that order; the timer waits PACK_TIMER_SCALE intervals if any member was a
## slime pack. With one member (every event before 150 s) the rng calls are exactly the run-8b ones.
## Revision 31 (replaces the interval, members-per-event and slow-down windows of Revisions 4.4-27): the first group at
## 1 s (spawn_timer); from the next tick spawn_owed drops by endless_spawn_rate(t) x delta / 60 and a group is drawn
## each time it is <= 0, adding its size back (1, or PACK_SIZE for a slime pack) and keeping the remainder. One type per
## group (_endless_type()); bosses and summons are not counted.
func _endless_tick(delta: float) -> void:
	if spawn_owed < 0.0:
		spawn_timer -= delta
		if spawn_timer > 0.0:
			return
		spawn_owed = 0.0
		spawn_owed += _endless_group()
		return
	spawn_owed -= Tuning.endless_spawn_rate(elapsed) * delta / 60.0
	while spawn_owed <= 0.0:
		spawn_owed += _endless_group()


## Revision 31: one natural group of one type; returns how many enemies it brought.
func _endless_group() -> int:
	spawn_events += 1
	var type := _endless_type()
	if type == &"slime":
		_place_pack(&"slime")
		return Tuning.PACK_SIZE
	spawn_scarecrow(Vector2(rng.randf_range(60.0, Tuning.VIEW.x - 60.0), -40.0), type)
	return 1


func _endless_type() -> StringName:
	var total := 0.0
	for k: StringName in Tuning.ENDLESS_TYPES:
		if elapsed >= Tuning.ENDLESS_UNLOCK[k] - EVENT_EPSILON:
			total += Tuning.ENDLESS_WEIGHT[k]
	var r := rng.randf() * total
	var chosen: StringName = &"scarecrow"
	for k: StringName in Tuning.ENDLESS_TYPES:
		if elapsed >= Tuning.ENDLESS_UNLOCK[k] - EVENT_EPSILON:
			chosen = k
			r -= Tuning.ENDLESS_WEIGHT[k]
			if r < 0.0:
				break
	return chosen


## A10 run 8 (Revision 14.3): Repairer adds its rate x delta to the gate, capped at GATE_HP (this script
## stays the only writer of gate_hp); Storm, every storm_period() s from when it was taken, calls
## conduct_hit() on every live enemy on screen (their own conduction or shock; no chain, no element).
func _tick_cards(delta: float) -> void:
	var rate := mods.repair_rate()
	if rate > 0.0:
		gate_hp = minf(gate_hp + rate * delta, Tuning.GATE_HP)
	var period := mods.storm_period()
	if period > 0.0:
		storm_left -= delta
		if storm_left <= EVENT_EPSILON:
			storm_left += period
			storm_discharged.emit()
			for e in enemies.get_children():
				var s := e as Scarecrow
				if s == null or s.is_dead() or s.is_queued_for_deletion():
					continue
				var p := s.global_position
				if p.x >= 0.0 and p.x <= Tuning.VIEW.x and p.y >= 0.0 and p.y <= Tuning.VIEW.y:
					s.conduct_hit()


func _unhandled_input(event: InputEvent) -> void:
	if state != State.PLAYING and event.is_action_pressed("restart"):
		reset()


func _on_attacking_gate(amount: float) -> void:
	if state != State.PLAYING or not gate_damage_enabled:
		return
	gate_hp = maxf(gate_hp - amount * gate_damage_factor, 0.0)
	if gate_hp <= 0.0:
		_end(State.LOST)


func _end(result: State) -> void:
	world.process_mode = Node.PROCESS_MODE_DISABLED   # freeze the field; HUD shows the result
	archer.clear_mark()                               # A10 run 8c: the end of a run clears the mark (Revision 17.1)
	if _save:                                         # A10 run 5: a new record is saved, nothing else
		_save.record_run(save_slot(), result == State.WON, gate_hp, elapsed)
	_set_state(result)


func _set_state(s: State) -> void:
	state = s
	state_changed.emit(s)
