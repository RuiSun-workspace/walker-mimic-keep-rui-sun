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
var spawn_timer := 0.0
var next_spawn_index := 0          # A9: the spawn order steering breaks ties by; zeroed in reset()
var spawn_events := 0              # A9: spawn events since the start of the run (R9 packs); zeroed in reset()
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


func _offer_cards() -> void:
	offers_made += 1
	next_card_kills = Tuning.card_threshold(offers_made)
	var avail := available_cards()
	if avail.is_empty():
		return
	card_offer = draw_cards(avail, card_rng, Tuning.CARD_OFFER_SIZE)
	card_offered.emit()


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
			storm_left = mods.storm_period()      # Revision 14.6: the 6 s start when the card is taken
	cards_taken.append(id)
	card_offer.clear()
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
	spawn_timer = 1.0
	next_spawn_index = 0
	spawn_events = 0
	archer.position = ARCHER_START
	archer.fire_cooldown = 0.0
	archer.cancel_shot()
	archer.reset_element()
	card_offer.clear()                 # A10 run 6: a restart clears the card state
	cards_taken.clear()
	offers_made = 0
	next_card_kills = Tuning.card_threshold(0)
	gate_damage_factor = 1.0
	mods.levels.clear()                # A10 run 8: every card level back to 0 (same RunMods object)
	storm_left = 0.0
	# A10 run 4: PROTOTYPE and ENDLESS make no rng call here (today's rng sequence is untouched).
	match mode:
		Mode.ENCOUNTER_1:
			rng.seed = Tuning.ENCOUNTER_1_SEED
		Mode.ENCOUNTER_2:
			rng.seed = Tuning.ENCOUNTER_2_SEED
	_schedule = encounter_schedule(mode)
	_next_event = 0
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
	var s := (ENEMY_SCENES[type] as PackedScene).instantiate() as Scarecrow
	s.position = at
	s.spawn_index = next_spawn_index
	s.mods = mods                      # A10 run 8: read-only reference to the run's card levels
	if mode == Mode.ENDLESS:           # Revision 16: later Endless enemies are tougher (1.0 before 210 s)
		s.hp = s.max_hp() * Tuning.endless_hp_factor(elapsed)
	next_spawn_index += 1
	s.died.connect(func() -> void: kills += 1)
	s.attacking_gate.connect(_on_attacking_gate)
	enemies.add_child(s)
	return s


func spawn_interval() -> float:
	var t := clampf(elapsed / Tuning.SURVIVE_TIME, 0.0, 1.0)
	if spawn_interval_override != Vector2.ZERO:
		return lerpf(spawn_interval_override.x, spawn_interval_override.y, t)
	return lerpf(Tuning.SPAWN_INTERVAL_START, Tuning.SPAWN_INTERVAL_END, t)


func _physics_process(delta: float) -> void:
	if state != State.PLAYING:
		return
	# A10 run 6: an offer pauses the tree (run_menus.gd) before this tick advances anything.
	if cards_enabled() and card_offer.is_empty() and kills >= next_card_kills:
		_offer_cards()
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
				spawn_scarecrow(Vector2(cx, -40.0), &"iron")
				spawn_scarecrow(Vector2(cx + Tuning.ENC2_SHIELD_OFFSET, -40.0), &"shield")


## Revision 4.4: one event whenever the timer runs out; the type is drawn by weight from the types
## unlocked at this elapsed time, then (single enemies) the x. A slime event is a pack and the next event
## waits PACK_TIMER_SCALE intervals.
func _endless_tick(delta: float) -> void:
	spawn_timer -= delta
	if spawn_timer > 0.0:
		return
	spawn_events += 1
	var type := _endless_type()
	var interval := Tuning.endless_interval(elapsed)
	if type == &"slime":
		spawn_timer += interval * Tuning.PACK_TIMER_SCALE
		_place_pack(&"slime")
	else:
		spawn_timer += interval
		spawn_scarecrow(Vector2(rng.randf_range(60.0, Tuning.VIEW.x - 60.0), -40.0), type)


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
	if _save:                                         # A10 run 5: a new record is saved, nothing else
		_save.record_run(save_slot(), result == State.WON, gate_hp, elapsed)
	_set_state(result)


func _set_state(s: State) -> void:
	state = s
	state_changed.emit(s)
